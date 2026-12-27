part of 'store.dart';

/// Premium subscription actions, split out of store.dart
/// (maintainability step 1: same library, same behavior).
extension TalaashStorePremium on TalaashStore {
  // ---- Premium (manual payment + admin activation) ----
  Future<TPremiumSubscription> startPremium(PremiumPlan plan) async {
    final uid = _uid;
    if (uid == null) throw const PaymentException('Please sign in again.');
    final existing = premiumSubscriptions.where(
      (s) =>
          s.planId == plan.id &&
          (s.status == 'pending_payment' ||
              s.status == 'pending_verification' ||
              s.isActive),
    );
    if (existing.isNotEmpty) return existing.first;
    final id = await _product.createPremiumSubscription(
      userId: uid,
      userName: name,
      planId: plan.id,
      amount: plan.pricePkr,
    );
    final sub = TPremiumSubscription(
      docId: id,
      userId: uid,
      planId: plan.id,
      amount: plan.pricePkr,
    );
    premiumSubscriptions.insert(0, sub);
    refresh();
    return sub;
  }

  Future<void> submitPremiumPayment(
    TPremiumSubscription sub, {
    required String paymentMethod,
    required String tid,
    Uint8List? screenshotBytes,
    String? screenshotName,
  }) async {
    final uid = _uid;
    if (uid == null || sub.docId == null) {
      throw const PaymentException('Please sign in again.');
    }
    if (!manualPaymentMethods.containsKey(paymentMethod)) {
      throw const PaymentException('Please choose JazzCash or Easypaisa.');
    }
    if (!isValidTid(tid)) {
      throw const PaymentException(
        'Please enter a valid Transaction ID (TID) from your JazzCash/Easypaisa receipt.',
      );
    }
    if (!canTransitionPremium(sub.status, 'pending_verification')) {
      throw PaymentException(
        'Premium payment cannot be submitted while it is ${sub.status}.',
      );
    }
    var screenshotUrl = '';
    if (screenshotBytes != null) {
      screenshotUrl = await mediaRepository.uploadPaymentScreenshot(
        applicationId: 'premium_${sub.docId}',
        uid: uid,
        bytes: screenshotBytes,
        filename: screenshotName ?? 'premium_payment.jpg',
      );
    }
    await _product.submitPremiumPayment(
      sub.docId!,
      paymentMethod: paymentMethod,
      paymentNumber: manualPaymentNumber,
      tid: tid.trim(),
      screenshotUrl: screenshotUrl,
      submittedBy: uid,
    );
    sub.status = 'pending_verification';
    sub.paymentMethod = paymentMethod;
    sub.tid = tid.trim();
    sub.screenshotUrl = screenshotUrl;
    refresh();
  }

  /// Admin activates premium after verifying the TID (escrow pattern).
  Future<void> adminActivatePremium(TPremiumSubscription sub) async {
    final uid = _uid;
    final plan = premiumPlanById(sub.planId);
    if (uid == null || sub.docId == null || plan == null) return;
    if (!canTransitionPremium(sub.status, 'active')) {
      throw const PaymentException(
        'Only a premium payment pending verification can be activated.',
      );
    }
    final expires = premiumExpiry(DateTime.now(), plan);
    await _product.activatePremium(
      sub.docId!,
      userId: sub.userId,
      verifiedBy: uid,
      expiresAt: expires,
    );
    sub.status = 'active';
    sub.expiresAt = expires;
    pendingPremium.removeWhere((x) => x.docId == sub.docId);
    if (sub.userId != uid) {
      _notify(
        sub.userId,
        'Your Talaash Premium is now active',
        route: '/premium_plans',
      );
    }
    refresh();
  }

  Future<void> adminRejectPremium(TPremiumSubscription sub, String note) async {
    final uid = _uid;
    if (uid == null || sub.docId == null) return;
    if (!canTransitionPremium(sub.status, 'pending_payment')) {
      throw const PaymentException(
        'Only a premium payment pending verification can be rejected.',
      );
    }
    final clean = note.trim().isEmpty
        ? 'We could not verify this payment. Please check the amount and TID, then submit again.'
        : note.trim();
    await _product.rejectPremium(
      sub.docId!,
      verifiedBy: uid,
      rejectionNote: clean,
    );
    sub.status = 'pending_payment';
    sub.rejectionNote = clean;
    pendingPremium.removeWhere((x) => x.docId == sub.docId);
    if (sub.userId != uid) {
      _notify(
        sub.userId,
        'Premium payment could not be verified. Please review and resubmit.',
        route: '/premium_plans',
      );
    }
    refresh();
  }
}
