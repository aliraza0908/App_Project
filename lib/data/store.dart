import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/utils.dart';
import '../core/parity.dart';
import '../core/structure.dart';
import '../features/applications/data/datasources/application_firestore_datasource.dart';
import '../features/applications/data/repositories/application_repository_impl.dart';
import '../features/applications/domain/entities/application.dart';
import '../features/applications/domain/repositories/application_repository.dart';
import '../features/applications/domain/usecases/application_usecases.dart';
import '../features/auth/data/datasources/firebase_auth_datasource.dart';
import '../features/auth/data/repositories/auth_repository_impl.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/gigs/data/datasources/gig_firestore_datasource.dart';
import '../features/gigs/data/repositories/gig_repository_impl.dart';
import '../features/gigs/domain/repositories/gig_repository.dart';
import '../features/messages/data/datasources/message_firestore_datasource.dart';
import '../features/messages/data/repositories/message_repository_impl.dart';
import '../features/messages/domain/repositories/message_repository.dart';
import '../features/ai/smart_helper.dart';
import '../features/messages/domain/usecases/message_usecases.dart';
import '../features/media/data/cloudinary_media_repository.dart';
import '../features/media/data/student_card_storage.dart';
import '../features/notifications/data/push_notification_service.dart';
import '../features/media/domain/media_repository.dart';
import '../features/payments/data/payment_gateways.dart';
import '../features/payments/domain/manual_payment.dart';
import '../features/payments/domain/payment_gateway.dart';
import '../features/payments/domain/reconciliation.dart';
import '../features/reviews/data/review_repository.dart';
import '../features/reviews/domain/review.dart';
import 'feed_guard.dart';
import 'notification_repository.dart';
import 'product_repository.dart';
import '../features/product/domain/product_logic.dart';
import '../features/student/domain/linkedin_profile.dart';
import 'portfolio_repository.dart';
import 'post_repository.dart';
import 'project_repository.dart';
import 'report_repository.dart';
import 'roll_claims.dart';
import 'saved_repository.dart';
import 'user_repository.dart';
import '../shared/models/app_entities.dart';

export 'app_scope.dart';
export '../shared/models/app_entities.dart';

part 'store_premium.dart';

/// App-level state holder (shared ViewModel for secondary features).
///
/// Data flow: View -> TalaashStore -> Repository -> Firestore, and back
/// through stream subscriptions started on sign-in ([_hydrate]).
/// Mutations update local state optimistically and write through the
/// repositories; Firestore streams then confirm the real state.
/// Only UI preferences are kept in SharedPreferences — never content.
class TalaashStore extends ChangeNotifier {
  TalaashStore({
    AuthRepository? authRepository,
    GigRepository? gigRepository,
    ApplicationRepository? applicationRepository,
    MessageRepository? messageRepository,
  }) : authRepository =
           authRepository ?? AuthRepositoryImpl(FirebaseAuthDatasource()),
       gigRepository =
           gigRepository ?? GigRepositoryImpl(GigFirestoreDatasource()),
       applicationRepository =
           applicationRepository ??
           ApplicationRepositoryImpl(ApplicationFirestoreDatasource()),
       messageRepository =
           messageRepository ??
           MessageRepositoryImpl(MessageFirestoreDatasource());

  final AuthRepository authRepository;
  final GigRepository gigRepository;
  final ApplicationRepository applicationRepository;
  final MessageRepository messageRepository;
  final _posts = PostRepository();
  final _projects = ProjectRepository();
  final _notifications = NotificationRepository();
  final _portfolioRepo = PortfolioRepository();
  final _saved = SavedRepository();
  final _users = UserRepository();
  final _reports = ReportRepository();
  final _product = ProductRepository();
  final MediaRepository mediaRepository = CloudinaryMediaRepository();
  final _studentCards = StudentCardStorage();
  final _reviewsRepo = ReviewRepository();
  final PaymentGateway paymentGateway = defaultPaymentGateway();
  final List<Review> reviews = [];
  double myRatingAverage = 0;
  int myRatingCount = 0;

  bool hasReviewed(String applicationId) => reviews.any(
    (r) => r.applicationId == applicationId && r.reviewerId == _uid,
  );

  void _applyRatings() {
    final uid = _uid;
    if (uid != null) {
      final mine = ratingSummary(reviews, uid);
      myRatingAverage = mine.average;
      myRatingCount = mine.count;
    }
    for (final m in members) {
      if (m.uid == null) continue;
      final summary = ratingSummary(reviews, m.uid!);
      m.ratingAverage = summary.average;
      m.ratingCount = summary.count;
    }
  }

  Future<void> submitReview(TApplication a, int rating, String text) async {
    if (!canInteract) throw PaymentException(verificationBanner);
    final uid = _uid;
    if (uid == null) throw const PaymentException('Please sign in again.');
    if (a.docId == null) {
      throw const PaymentException('This application is not saved yet.');
    }
    if (a.status != 'Completed') {
      throw const PaymentException('Reviews open after the work is Completed.');
    }
    final reviewee = a.applicantId == uid ? a.ownerId : a.applicantId;
    if (reviewee == null || reviewee.isEmpty) {
      throw const PaymentException(
        'Could not find the other person to review.',
      );
    }
    await _reviewsRepo.submit(
      Review(
        id: '${a.docId}_$uid',
        applicationId: a.docId!,
        reviewerId: uid,
        revieweeId: reviewee,
        rating: rating,
        text: text,
        reviewerName: name,
      ),
    );
    _notify(reviewee, '$name left you a $rating-star review');
  }

  /// Applications whose manual payment awaits admin verification.
  /// Populated only for admin accounts (see [_watchAdminPayments]).
  final List<TApplication> pendingVerificationPayments = [];
  bool _adminPaymentsWatching = false;
  bool _adminProductWatching = false;

  /// Payer submits a manual JazzCash/Easypaisa payment: uploads the
  /// optional screenshot, writes the TID/proof fields and moves the
  /// escrow to pending_verification for admin verification.
  Future<void> submitManualPayment(
    TApplication a, {
    required String paymentMethod,
    required String tid,
    required String payerNumber,
    Uint8List? screenshotBytes,
    String? screenshotName,
    void Function(double progress)? onProgress,
  }) async {
    final uid = _uid;
    if (uid == null) throw const PaymentException('Please sign in again.');
    if (a.docId == null) {
      throw const PaymentException(
        'This application is not saved yet. Please try again in a moment.',
      );
    }
    if (a.amount <= 0) {
      throw const PaymentException(
        'This application has no valid amount to fund.',
      );
    }
    if (a.status != 'Accepted') {
      throw const PaymentException(
        'Escrow can be funded only after the application is Accepted.',
      );
    }
    if (payerIdFor(a) != uid) {
      throw const PaymentException('Only the payer can fund this escrow.');
    }
    final cleanPayerNumber = normalizePkMobile(payerNumber);
    if (cleanPayerNumber == null) {
      throw const PaymentException(
        'Enter the JazzCash/Easypaisa number you paid from (03XX-XXXXXXX).',
      );
    }
    if (!manualPaymentMethods.containsKey(paymentMethod)) {
      throw const PaymentException('Please choose JazzCash or Easypaisa.');
    }
    if (!isValidTid(tid)) {
      throw const PaymentException(
        'Please enter a valid Transaction ID (TID) from your JazzCash/Easypaisa receipt.',
      );
    }
    if (!canTransitionPayment(a.paymentStatus, 'pending_verification')) {
      throw PaymentException(
        'Payment cannot be submitted while it is ${paymentStatusLabel(a.paymentStatus).toLowerCase()}.',
      );
    }
    final cleanTid = tid.trim();
    // Duplicate TID guard: (1) any application already visible to me,
    // (2) a Firestore query for the same TID, (3) a create-only
    // paymentTids/{tid} registry doc so a TID used by another user
    // (whose application I cannot read) is still rejected.
    if (applications.any((x) => x.docId != a.docId && x.tid == cleanTid)) {
      throw const PaymentException(
        'This Transaction ID (TID) was already used. Enter the TID from this payment only.',
      );
    }
    final db = FirebaseFirestore.instance;
    try {
      final dup = await db
          .collection('applications')
          .where('tid', isEqualTo: cleanTid)
          .limit(1)
          .get();
      if (dup.docs.any((d) => d.id != a.docId)) {
        throw const PaymentException(
          'This Transaction ID (TID) was already used. Enter the TID from this payment only.',
        );
      }
    } on PaymentException {
      rethrow;
    } on FirebaseException catch (e) {
      // A matching application owned by someone else is unreadable, so
      // the query is denied; the registry doc below is the real guard.
      if (e.code != 'permission-denied') rethrow;
    }
    var screenshotUrl = '';
    if (screenshotBytes != null) {
      screenshotUrl = await mediaRepository.uploadPaymentScreenshot(
        applicationId: a.docId!,
        uid: uid,
        bytes: screenshotBytes,
        filename: screenshotName ?? 'payment_screenshot.jpg',
        onProgress: onProgress,
      );
    }
    final tidRef = db.collection('paymentTids').doc(cleanTid);
    try {
      await tidRef.set({
        'uid': uid,
        'applicationId': a.docId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' || e.code == 'already-exists') {
        throw const PaymentException(
          'This Transaction ID (TID) was already used. Enter the TID from this payment only.',
        );
      }
      rethrow;
    }
    try {
      // One atomic write incl. the payer's own number (the repository
      // method cannot carry payerNumber; rules validate every field).
      await db.collection('applications').doc(a.docId!).update({
        'paymentStatus': 'pending_verification',
        'paymentMethod': paymentMethod,
        'paymentNumber': manualPaymentNumber,
        'payerNumber': cleanPayerNumber,
        'tid': cleanTid,
        'screenshotUrl': screenshotUrl,
        'submittedBy': uid,
        'submittedAt': FieldValue.serverTimestamp(),
        'rejectionNote': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Free the TID so the payer can retry the same real payment.
      try {
        await tidRef.delete();
      } catch (_) {}
      rethrow;
    }
    payerNumberByApplication[a.docId!] = cleanPayerNumber;
    a.paymentStatus = 'pending_verification';
    a.paymentMethod = paymentMethod;
    a.paymentNumber = manualPaymentNumber;
    a.tid = tid.trim();
    a.screenshotUrl = screenshotUrl;
    a.submittedBy = uid;
    a.submittedAt = DateTime.now();
    a.rejectionNote = '';
    final seller = sellerIdFor(a);
    if (seller != null && seller != uid) {
      _notify(
        seller,
        'Payment for ${a.targetTitle} was submitted and is pending verification',
        route: '/payments_overview',
      );
    }
    refresh();
  }

  /// Admin verifies a manual payment: pending_verification -> funded.
  Future<void> verifyManualPayment(TApplication a) async {
    final uid = _uid;
    if (uid == null || a.docId == null) return;
    if (!canTransitionPayment(a.paymentStatus, 'funded')) {
      throw PaymentException(
        'Only a payment pending verification can be verified.',
      );
    }
    await applicationRepository.verifyManualPayment(a.docId!, verifiedBy: uid);
    a.paymentStatus = 'funded';
    a.verifiedBy = uid;
    a.verifiedAt = DateTime.now();
    a.rejectionNote = '';
    pendingVerificationPayments.removeWhere((p) => p.docId == a.docId);
    for (final other in [a.ownerId, a.applicantId]) {
      if (other != null && other != uid) {
        _notify(
          other,
          'Payment for ${a.targetTitle} is verified and funded in escrow',
          route: '/payments_overview',
        );
      }
    }
    refresh();
  }

  /// Admin rejects a manual payment: back to pending, with a note the
  /// payer sees so they can pay again and resubmit.
  Future<void> rejectManualPayment(TApplication a, String note) async {
    final uid = _uid;
    if (uid == null || a.docId == null) return;
    if (!canTransitionPayment(a.paymentStatus, 'pending')) {
      throw PaymentException(
        'Only a payment pending verification can be rejected.',
      );
    }
    final cleanNote = note.trim().isEmpty
        ? 'We could not verify this payment. Please check the amount and TID, then submit again.'
        : note.trim();
    await applicationRepository.rejectManualPayment(
      a.docId!,
      verifiedBy: uid,
      rejectionNote: cleanNote,
    );
    a.paymentStatus = 'pending';
    a.verifiedBy = uid;
    a.verifiedAt = DateTime.now();
    a.rejectionNote = cleanNote;
    pendingVerificationPayments.removeWhere((p) => p.docId == a.docId);
    final payer = a.submittedBy ?? a.ownerId;
    if (payer != null && payer != uid) {
      _notify(
        payer,
        'Payment for ${a.targetTitle} could not be verified. Please review and resubmit.',
        route: '/payments_overview',
      );
    }
    refresh();
  }

  /// Escrow step via the payment gateway, then persist the new state.
  /// Manual payments can never be self-funded: 'funded' is reached
  /// only through admin verification (or the future Stripe gateway).
  Future<void> changePaymentStatus(TApplication a, String next) async {
    if (a.docId == null) {
      throw const PaymentException('This application is not saved yet.');
    }
    if (a.amount <= 0) {
      throw const PaymentException('This application has no valid amount.');
    }
    if ((next == 'released' || next == 'refunded') && payerIdFor(a) != _uid) {
      throw const PaymentException(
        'Only the payer can release or refund this escrow.',
      );
    }
    if (disputeFreezesMoney(a.disputeStatus)) {
      throw const PaymentException(
        'A dispute is open on this escrow. The money stays frozen until our team resolves it.',
      );
    }
    if (!canTransitionPayment(a.paymentStatus, next)) {
      throw PaymentException(
        'Cannot move payment from ${a.paymentStatus} to $next.',
      );
    }
    if (next == 'funded' && paymentGateway is! StripePaymentGateway) {
      throw const PaymentException(
        'Please pay via JazzCash or Easypaisa and submit your Transaction ID (TID) for verification.',
      );
    }
    switch (next) {
      case 'funded':
        await paymentGateway.fundEscrow(
          applicationId: a.docId!,
          amountPkr: a.amount,
        );
      case 'released':
        await paymentGateway.releaseEscrow(
          applicationId: a.docId!,
          amountPkr: a.amount,
        );
      case 'refunded':
        await paymentGateway.refundEscrow(
          applicationId: a.docId!,
          amountPkr: a.amount,
        );
    }
    if (next == 'released') {
      // Release creates the admin payout queue record on the same doc:
      // payoutStatus='pending_payout' + seller + amount. An admin then
      // transfers JazzCash/Easypaisa to the seller's saved payout
      // number (users/{sellerId}/private/payout) and marks it paid.
      final seller = sellerIdFor(a);
      await FirebaseFirestore.instance
          .collection('applications')
          .doc(a.docId!)
          .update({
            'paymentStatus': 'released',
            'payoutStatus': 'pending_payout',
            'payoutSellerId': seller,
            'payoutAmount': a.amount,
            'payoutRequestedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
      payoutStatusByApplication[a.docId!] = 'pending_payout';
    } else {
      await applicationRepository.updatePaymentStatus(a.docId!, next);
    }
    a.paymentStatus = next;
    final seller = sellerIdFor(a);
    if (seller != null && seller != _uid) {
      _notify(
        seller,
        'Payment for ${a.targetTitle} is now $next',
        route: '/payments_overview',
      );
    }
    refresh();
  }

  /// Either party raises a dispute while Talaash holds the money
  /// (funded, or released with payout still pending). Opening a
  /// dispute freezes release/refund/payout until an admin resolves
  /// it (enforced in firestore.rules as well as here).
  Future<void> raiseDispute(TApplication a, String reason) async {
    final uid = _uid;
    if (uid == null) throw const PaymentException('Please sign in again.');
    if (a.docId == null) {
      throw const PaymentException('This application is not saved yet.');
    }
    if (uid != a.applicantId && uid != a.ownerId) {
      throw const PaymentException('Only the two parties can raise a dispute.');
    }
    final clean = reason.trim();
    if (clean.length < 10 || clean.length > 500) {
      throw const PaymentException(
        'Please describe the problem in 10 to 500 characters.',
      );
    }
    if (!canRaiseDispute(
      paymentStatus: a.paymentStatus,
      payoutStatus: payoutStatusFor(a),
      disputeStatus: a.disputeStatus,
    )) {
      throw const PaymentException(
        'A dispute can be raised only while the escrow is funded or the payout is still pending.',
      );
    }
    await FirebaseFirestore.instance
        .collection('applications')
        .doc(a.docId!)
        .update({
          'disputeStatus': 'open',
          'disputeBy': uid,
          'disputeReason': clean,
          'disputeOpenedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
    a.disputeStatus = 'open';
    a.disputeBy = uid;
    a.disputeReason = clean;
    final other = uid == a.applicantId ? a.ownerId : a.applicantId;
    if (other != null && other != uid) {
      _notify(
        other,
        'A dispute was opened on ${a.targetTitle}. The escrow is frozen until our team reviews it.',
        route: '/payments_overview',
      );
    }
    refresh();
  }

  /// Admin resolves an open dispute. Outcomes: 'release' (seller
  /// gets paid), 'refund' (payer gets the money back), 'keep'
  /// (escrow stays exactly as it was). Works from the raw document
  /// fields so the admin transaction screen can call it directly.
  Future<void> resolveDispute({
    required String applicationId,
    required String outcome,
    required String note,
    required String paymentStatus,
    String? payoutStatus,
    required int amount,
    String? sellerId,
    String? payerId,
    String targetTitle = 'your escrow',
  }) async {
    final uid = _uid;
    if (uid == null) throw const PaymentException('Please sign in again.');
    if (!disputeOutcomes.containsKey(outcome)) {
      throw const PaymentException('Choose how this dispute ends.');
    }
    final cleanNote = note.trim();
    if (cleanNote.length < 5 || cleanNote.length > 500) {
      throw const PaymentException(
        'Add a short resolution note both parties can read.',
      );
    }
    final update = <String, Object?>{
      'disputeStatus': 'resolved_$outcome',
      'disputeResolvedBy': uid,
      'disputeResolvedAt': FieldValue.serverTimestamp(),
      'disputeResolutionNote': cleanNote,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (outcome == 'release' && paymentStatus == 'funded') {
      update.addAll({
        'paymentStatus': 'released',
        'payoutStatus': 'pending_payout',
        'payoutSellerId': sellerId,
        'payoutAmount': amount,
        'payoutRequestedAt': FieldValue.serverTimestamp(),
      });
    } else if (outcome == 'refund') {
      update['paymentStatus'] = 'refunded';
      if (paymentStatus == 'released') {
        update['payoutStatus'] = 'cancelled';
      }
    }
    await FirebaseFirestore.instance
        .collection('applications')
        .doc(applicationId)
        .update(update);
    for (final party in [sellerId, payerId]) {
      if (party != null && party != uid) {
        _notify(
          party,
          'Dispute on $targetTitle resolved: ${disputeOutcomes[outcome]}. $cleanNote',
          route: '/payments_overview',
        );
      }
    }
    refresh();
  }

  /// Uploads an image for the signed-in user; returns download URL.
  Future<String> uploadImage(
    String folder,
    Uint8List bytes,
    String filename, {
    void Function(double)? onProgress,
  }) {
    final uid = _uid;
    if (uid == null) throw const MediaException('Please sign in again.');
    return mediaRepository.uploadImage(
      uid: uid,
      folder: folder,
      bytes: bytes,
      filename: filename,
      onProgress: onProgress,
    );
  }

  /// Uploads a post video (MP4/MOV/WebM); returns download URL.
  Future<String> uploadVideo(
    Uint8List bytes,
    String filename, {
    void Function(double)? onProgress,
  }) {
    final uid = _uid;
    if (uid == null) throw const MediaException('Please sign in again.');
    return mediaRepository.uploadVideo(
      uid: uid,
      bytes: bytes,
      filename: filename,
      onProgress: onProgress,
    );
  }

  String role = 'student';
  String name = '';
  String email = '';
  String about = '';
  String skills = '';
  String university = '';
  int semester = 1;

  /// users/{uid}.blockedUsers — people I blocked (messaging guard).
  Set<String> blockedUsers = {};

  /// Client-side message spam guard: max 20/minute, 700ms cooldown.
  final RateLimiter _messageRateLimiter = RateLimiter();
  bool signedIn = false;

  /// True while the first Firestore streams are still arriving.
  bool loading = false;

  /// Set when a Firestore stream/profile load fails, so screens can
  /// show an error instead of a skeleton that never ends.
  String? loadError;

  /// Last background-write failure, surfaced instead of swallowed so
  /// the UI never claims success for a write the server rejected.
  String? lastWriteError;

  /// Seller payout destination (private doc users/{uid}/private/payout).
  String payoutNumber = '';
  String payoutMethod = 'jazzcash';

  /// application docId -> payoutStatus ('pending_payout' | 'paid').
  final Map<String, String> payoutStatusByApplication = {};

  /// application docId -> payer's own JazzCash/Easypaisa number.
  final Map<String, String> payerNumberByApplication = {};

  String? payerIdFor(TApplication a) => applicationPayerId(
    targetType: a.targetType,
    applicantId: a.applicantId,
    ownerId: a.ownerId,
  );
  String? sellerIdFor(TApplication a) => applicationSellerId(
    targetType: a.targetType,
    applicantId: a.applicantId,
    ownerId: a.ownerId,
  );
  bool isPayer(TApplication a) => _uid != null && payerIdFor(a) == _uid;
  bool isSeller(TApplication a) => _uid != null && sellerIdFor(a) == _uid;

  /// Payout state for the card: stored value when known, otherwise a
  /// released escrow is by definition awaiting admin transfer.
  String? payoutStatusFor(TApplication a) =>
      payoutStatusByApplication[a.docId] ??
      (a.paymentStatus == 'released' ? 'pending_payout' : null);

  bool hasAppliedToGig(TGig g) =>
      gigApplications.containsKey(g.id) ||
      applications.any(
        (a) =>
            a.targetType == 'gig' &&
            a.projectId == g.id &&
            a.applicantId == _uid &&
            a.status != 'Rejected' &&
            a.status != 'Withdrawn',
      );
  bool hasAppliedToProject(TProject p) => applications.any(
    (a) =>
        a.targetType == 'project' &&
        a.projectId == p.id &&
        a.applicantId == _uid &&
        a.status != 'Rejected' &&
        a.status != 'Withdrawn',
  );

  /// Saves the seller payout destination to the private subcollection
  /// (owner + admin read only; never on the public profile doc).
  Future<void> savePayoutDetails(String number, String method) async {
    final uid = _uid;
    if (uid == null) throw const PaymentException('Please sign in again.');
    if (!manualPaymentMethods.containsKey(method)) {
      throw const PaymentException('Please choose JazzCash or Easypaisa.');
    }
    final clean = normalizePkMobile(number);
    if (clean == null) {
      throw const PaymentException(
        'Enter a valid JazzCash/Easypaisa number (03XX-XXXXXXX).',
      );
    }
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('private')
        .doc('payout')
        .set({
          'payoutNumber': clean,
          'payoutMethod': method,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
    payoutNumber = clean;
    payoutMethod = method;
    refresh();
  }

  /// 'system' | 'light' | 'dark' — persisted UI preference.
  String themeModeName = 'system';
  ThemeMode get themeMode => switch (themeModeName) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
  void setThemeMode(String name) {
    themeModeName = name;
    refresh();
  }

  /// First-launch onboarding shown once.
  bool onboardingSeen = false;
  void markOnboardingSeen() {
    onboardingSeen = true;
    refresh();
  }

  String photoUrl = '';

  /// LinkedIn-style profile fields (users/{uid}): headline, cover
  /// banner, public username, Open-to-work, services / experience
  /// sections, interest tags, contact-info privacy and the search
  /// appearance counter. Defaults mean "not set"; contact details
  /// are connections-only until the owner chooses otherwise.
  String headline = '';
  String coverUrl = '';
  String username = '';
  bool openToWork = false;
  List<String> openTo = [];
  String openToNote = '';
  List<ProfileEntry> services = [];
  List<ProfileEntry> experience = [];
  List<String> interests = [];
  String contactPrivacy = 'connections';
  String phone = '';
  bool showPhone = false;
  int mySearchAppearances = 0;
  List<ProfileEntry> featured = [];
  int? birthdayMonth;
  int? birthdayDay;
  bool showBirthday = false;

  /// People-you-may-know dismissals + Not-interested posts +
  /// opportunity dismissals (real per-user state, never fake).
  Set<String> dismissedPeople = {};
  Set<String> hiddenPostIds = {};
  Set<String> dismissedOpportunities = {};
  List<String> oppPreferredTypes = [];
  String oppPreferredCity = '';
  bool oppAlerts = false;
  Set<String> mutedChatUids = {};
  Set<String> hiddenChatUids = {};

  /// Saved opportunity ids from users/{uid}/saved.
  Set<String> get savedOpportunityIds => {
    for (final key in _savedDocKeys)
      if (key.startsWith('opportunity_'))
        key.substring('opportunity_'.length),
  };

  /// connections/{pairId} documents involving me, by other uid:
  /// {status: pending|accepted, fromId, toId}.
  final Map<String, Map<String, dynamic>> _connectionDocs = {};

  /// My public profile link (username form when claimed).
  String get publicProfileLink =>
      publicProfileUrl(username: username, uid: _uid);

  /// Private dashboard: real profile views, post impressions and
  /// search appearances (see ProfileDashboard).
  ProfileDashboard get myDashboard => dashboardFor(
    profileViews: myProfileViews,
    searchAppearances: mySearchAppearances,
    myPosts: posts.where(isOwnPost),
  );

  /// Real connection count (relations where connected == true).
  int get myConnections => members.where((m) => m.connected).length;

  /// LinkedIn-style profile sections (users/{uid} lists of
  /// {title, detail, year}); empty until the user adds real entries.
  List<ProfileEntry> education = [];
  List<ProfileEntry> certificates = [];
  List<ProfileEntry> achievements = [];

  /// (label, done, weight) for every completeness ingredient, so the
  /// % and the "what's missing" hints can never disagree.
  List<(String, bool, int)> get _profileSteps => [
    ('Add your name', name.trim().isNotEmpty, 10),
    ('Add a profile photo', photoUrl.isNotEmpty, 15),
    ('Write an about section (20+ characters)', about.trim().length >= 20, 15),
    ('Add your skills', skills.trim().isNotEmpty, 15),
    ('Add portfolio work', portfolio.isNotEmpty, 15),
    ('Add your education', education.isNotEmpty, 10),
    ('Add a certificate', certificates.isNotEmpty, 10),
    ('Add an achievement', achievements.isNotEmpty, 10),
  ];

  /// 0-100 based on filled profile fields (see [_profileSteps]).
  int get profileCompleteness => _profileSteps
      .where((step) => step.$2)
      .fold(0, (total, step) => total + step.$3);

  /// Labels of the sections still missing, for the completeness card.
  List<String> get profileMissingSteps => [
    for (final step in _profileSteps)
      if (!step.$2) step.$1,
  ];
  bool notificationsEnabled = true;
  bool onlySavedFeed = false;
  bool discoverable = true;
  bool myVerified = false;
  String myVerificationStatus = 'none';
  String myVerificationMethod = '';
  String degree = '', rollNumber = '';

  /// Legacy public card URL (read-only, admin marks it legacy) and
  /// the private Storage path new cards use. Never write the URL.
  String studentCardUrl = '', studentCardPath = '';

  /// rollClaims document id for my institute+roll pair ('' for
  /// legacy accounts that have not claimed yet).
  String rollClaimId = '';
  String company = '', businessType = '', industry = '', city = '';

  /// Student CV + company affiliation (users/{uid}). CGPA is
  /// optional (null = not shared, never shown as 0).
  double? cgpa;
  String location = '';

  /// Opportunity-eligibility profile fields (users/{uid}): gender
  /// '' | 'female' | 'male' ('' = not shared) and province.
  /// Eligibility gates read these; missing values block with an
  /// "add it to your profile" reason instead of guessing.
  String gender = '', province = '';
  List<ProfileEntry> profileProjects = [];
  List<ProfileEntry> internships = [];
  String companyId = '', companyName = '', companyRole = '';
  String get affiliationLabel => Affiliation.label(companyName, companyRole);

  /// Company pages are client accounts; this is my page name.
  String get companyDisplayNameValue => companyDisplayName(company, name);

  /// Real follower uids of my page (follows collection), for
  /// notifying followers when I publish as a company.
  Set<String> myFollowerIds = {};

  /// Followers who muted me — skipped by follower notifications
  /// (they still count as followers).
  Set<String> mutedFollowerIds = {};

  /// Authors I follow but muted (follows doc `muted: true`).
  Set<String> mutedAuthorIds = {};
  String verificationRejectionReason = '';
  String myCompanyStatus = '';
  String myCompanyRejectionReason = '';

  /// Pending/rejected student-card account: browse only.
  bool get verificationPending => StudentVerification.isPendingCard(
    myVerificationMethod,
    myVerificationStatus,
  );
  bool get canInteract => StudentVerification.canInteract(
    role,
    myVerificationMethod,
    myVerificationStatus,
  );
  String get verificationBanner => verificationPending
      ? 'Verification is pending. Your account will be activated after verification.'
      : '';
  String get myBadgeLabel =>
      StudentVerification.badgeLabel(myVerificationMethod, myVerified);
  bool premiumWaitlist = false;
  // Product-level state (real Firestore data).
  final List<TEndorsement> endorsements = [];
  final List<TEndorsement> pendingEndorsements = [];
  final List<TPremiumSubscription> premiumSubscriptions = [];
  final List<TPremiumSubscription> pendingPremium = [];
  final List<TMilestone> milestones = [];
  String? milestonesApplicationId;
  Set<String> followingIds = {};
  int myFollowers = 0;
  int myFollowing = 0;
  int myProfileViews = 0;
  int myEndorsements = 0;
  DateTime? premiumUntil;
  bool get isPremium =>
      premiumUntil != null && premiumUntil!.isAfter(DateTime.now());
  int get myCompletedOrders => completedOrdersFor(
    applications.map((a) => (applicantId: a.applicantId, status: a.status)),
    _uid ?? '',
  );
  SellerLevel get mySellerLevel => sellerLevel(
    completedOrders: myCompletedOrders,
    ratingAverage: myRatingAverage,
    ratingCount: myRatingCount,
  );
  List<TEndorsement> get myApprovedEndorsements => endorsements
      .where((e) => e.studentId == _uid && e.status == 'approved')
      .toList();
  final Set<String> _viewedProfilesToday = {};
  final Set<String> _impressedPostsSession = {};
  final Set<String> _searchAppearancesToday = {};
  final Set<String> _viewedGigsSession = {};

  /// Posts already reported this session (one report per post per
  /// user; the reports stream also proves it after reload).
  final Set<String> _reportedPostIds = {};

  /// When I last published, for the client-side post rate limit.
  DateTime? _lastOwnPostAt;
  bool moderationEnabled = true;
  bool hiringEnabled = true;
  String search = '';
  String category = 'All';
  int? activePostId, activeGigId, activeProjectId, activeMemberId;
  bool applyProjectMode = false;
  String selectedGigPackage = 'Standard';
  int maxRate = 40000, minSemester = 1;
  final Map<int, String> gigApplications = {};
  final Set<int> savedProjects = {};
  final List<String> alerts = [];
  final List<String> portfolio = [];
  final Map<String, String> portfolioDetails = {};
  final Map<String, String> portfolioImages = {};
  final Map<String, String> _portfolioDocIds = {};
  final List<TPost> posts = [];
  final List<TGig> gigs = [];
  final List<TProject> projects = [];
  final List<TMember> members = [];
  final List<TApplication> applications = [];
  final List<TChat> chats = [];
  final List<TChatThread> chatThreads = [];

  /// Exact total unread across threads (sum of unreadCounts).
  int get totalUnreadMessages =>
      chatThreads.fold(0, (total, t) => total + t.unreadCount);
  bool get activeChatBlocked =>
      chatThreads.where((t) => t.docId == activeChatId).any((t) => t.blocked);
  bool get activeChatBlockedByMe => chatThreads
      .where((t) => t.docId == activeChatId)
      .any((t) => t.blockedByMe);
  bool get activeChatOtherTyping => chatThreads
      .where((t) => t.docId == activeChatId)
      .any((t) => t.otherTyping);
  final List<TReport> reports = [];
  String? activeChatId;
  String? activeChatOtherUid;
  String activeChatTitle = 'Conversation';
  String? _uid;
  String? get uid => _uid;
  int _next = 1;
  Timer? _saveTimer;
  StreamSubscription<String?>? _authSub;
  final List<StreamSubscription<dynamic>> _subs = [];
  StreamSubscription<dynamic>? _chatSub;
  // Lazy: constructing the store must not touch platform plugins
  // (keeps unit tests and first frame safe).
  SharedPreferencesAsync? _prefsInstance;
  SharedPreferencesAsync get _prefs =>
      _prefsInstance ??= SharedPreferencesAsync();
  static const _storageKey = 'talaash_settings_v3';

  void refresh() {
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 180), () {
      unawaited(saveSnapshot());
    });
  }

  /// Loads local UI preferences and starts listening to auth state.
  /// When a user is signed in, [_hydrate] subscribes to Firestore.
  Future<void> loadSnapshot() async {
    try {
      final raw = await _prefs.getString(_storageKey);
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        notificationsEnabled =
            data['notificationsEnabled'] as bool? ?? notificationsEnabled;
        onlySavedFeed = data['onlySavedFeed'] as bool? ?? onlySavedFeed;
        discoverable = data['discoverable'] as bool? ?? discoverable;
        moderationEnabled =
            data['moderationEnabled'] as bool? ?? moderationEnabled;
        hiringEnabled = data['hiringEnabled'] as bool? ?? hiringEnabled;
        role = data['role'] as String? ?? role;
        themeModeName = data['themeModeName'] as String? ?? themeModeName;
        onboardingSeen = data['onboardingSeen'] as bool? ?? onboardingSeen;
      }
    } catch (_) {
      // Preferences are optional; the app remains usable without them.
    }
    try {
      _authSub ??= authRepository.authStateChanges().listen(
        _onAuthChanged,
        onError: (Object e) {
          loading = false;
          loadError = 'Sign-in state could not be loaded.';
          notifyListeners();
        },
      );
    } catch (_) {
      // Firebase not initialized (e.g. widget tests): stay signed out.
    }
    notifyListeners();
  }

  Map<String, dynamic> snapshot() => {
    'role': role,
    'themeModeName': themeModeName,
    'onboardingSeen': onboardingSeen,
    'notificationsEnabled': notificationsEnabled,
    'onlySavedFeed': onlySavedFeed,
    'discoverable': discoverable,
    'moderationEnabled': moderationEnabled,
    'hiringEnabled': hiringEnabled,
  };

  Future<void> saveSnapshot() async {
    try {
      await _prefs.setString(_storageKey, jsonEncode(snapshot()));
    } catch (_) {}
  }

  void _onAuthChanged(String? uid) {
    if (uid == null) {
      _uid = null;
      signedIn = false;
      _cancelSubs();
      _clearContent();
      notifyListeners();
      return;
    }
    if (_uid == uid && signedIn) return;
    _uid = uid;
    signedIn = true;
    loading = true;
    _hydrate(uid);
  }

  void _clearContent() {
    posts.clear();
    gigs.clear();
    projects.clear();
    members.clear();
    applications.clear();
    chats.clear();
    chatThreads.clear();
    reports.clear();
    reviews.clear();
    pendingVerificationPayments.clear();
    _adminPaymentsWatching = false;
    alerts.clear();
    portfolio.clear();
    portfolioDetails.clear();
    portfolioImages.clear();
    _portfolioDocIds.clear();
    gigApplications.clear();
    savedProjects.clear();
    activeChatId = null;
    endorsements.clear();
    pendingEndorsements.clear();
    premiumSubscriptions.clear();
    pendingPremium.clear();
    milestones.clear();
    milestonesApplicationId = null;
    followingIds = {};
    myFollowers = 0;
    myFollowing = 0;
    myProfileViews = 0;
    myEndorsements = 0;
    premiumUntil = null;
    education = [];
    certificates = [];
    achievements = [];
    cgpa = null;
    location = '';
    gender = '';
    province = '';
    profileProjects = [];
    internships = [];
    companyId = '';
    companyName = '';
    companyRole = '';
    headline = '';
    coverUrl = '';
    username = '';
    openToWork = false;
    openTo = [];
    openToNote = '';
    services = [];
    experience = [];
    interests = [];
    contactPrivacy = 'connections';
    phone = '';
    showPhone = false;
    mySearchAppearances = 0;
    featured = [];
    birthdayMonth = null;
    birthdayDay = null;
    showBirthday = false;
    dismissedPeople = {};
    hiddenPostIds = {};
    dismissedOpportunities = {};
    oppPreferredTypes = [];
    oppPreferredCity = '';
    oppAlerts = false;
    mutedChatUids = {};
    hiddenChatUids = {};
    _connectionDocs.clear();
    _impressedPostsSession.clear();
    _searchAppearancesToday.clear();
    myFollowerIds = {};
    mutedFollowerIds = {};
    mutedAuthorIds = {};
    studentCardUrl = '';
    studentCardPath = '';
    rollClaimId = '';
    _reportedPostIds.clear();
    _lastOwnPostAt = null;
    _viewedProfilesToday.clear();
    _viewedGigsSession.clear();
    blockedUsers = {};
    university = '';
    _adminProductWatching = false;
    loadError = null;
    lastWriteError = null;
    payoutNumber = '';
    payoutMethod = 'jazzcash';
    payoutStatusByApplication.clear();
    payerNumberByApplication.clear();
  }

  void _cancelSubs() {
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    _subs.clear();
    unawaited(_chatSub?.cancel() ?? Future.value());
    _chatSub = null;
  }

  void _listen<T>(Stream<T> stream, void Function(T) onData) {
    _subs.add(
      stream.listen(
        onData,
        onError: (Object e) {
          loading = false;
          loadError =
              'Could not load data. Check your connection and try again.';
          notifyListeners();
        },
      ),
    );
  }

  /// Subscribes to every real collection the views read. Each stream
  /// replaces its list wholesale, so the UI always shows Firestore truth.
  void _hydrate(String uid) {
    _cancelSubs();
    unawaited(PushNotificationService.instance.saveTokenForUser(uid));
    unawaited(_loadProfile(uid));
    _listen(_posts.watchPosts(), (docs) {
      final savedIds = posts.where((p) => p.saved).map((p) => p.docId).toSet();
      posts
        ..clear()
        ..addAll(
          docs.map(
            (d) => TPost(
              stableIntId(d['_id'] as String),
              d['authorName'] as String? ?? 'Talaash user',
              d['text'] as String? ?? '',
              kind: d['kind'] as String? ?? 'Update',
              likes: (d['likes'] as num?)?.toInt() ?? 0,
              liked: (d['likedBy'] as List? ?? const []).contains(uid),
              saved: savedIds.contains(d['_id']),
              comments: (d['comments'] as List? ?? const []).map((c) {
                if (c is Map) return '${c['author'] ?? ''}: ${c['text'] ?? ''}';
                return c.toString();
              }).toList(),
              likedBy: (d['likedBy'] as List? ?? const [])
                  .map((e) => '$e')
                  .toList(),
              commentDetails: (d['comments'] as List? ?? const []).map((c) {
                if (c is Map) {
                  return TComment(
                    author: '${c['author'] ?? ''}',
                    text: '${c['text'] ?? ''}',
                    authorId: c['authorId'] as String?,
                    authorPhoto: c['authorPhoto'] as String?,
                  );
                }
                return TComment(author: '', text: c.toString());
              }).toList(),
              mediaName: d['mediaName'] as String?,
              mediaUrl: d['mediaUrl'] as String?,
              docId: d['_id'] as String,
              ownerId: d['authorId'] as String?,
              reposts: (d['reposts'] as num?)?.toInt() ?? 0,
              repostOf: d['repostOf'] as String?,
              originalAuthor: d['originalAuthor'] as String?,
              authorRole: d['authorRole'] as String? ?? '',
              createdAt: _timestampToDate(d['createdAt']),
              editedAt: _timestampToDate(d['editedAt']),
              impressions: (d['impressions'] as num?)?.toInt() ?? 0,
              audience: d['audience'] as String? ?? 'anyone',
              scheduledAt: _timestampToDate(d['scheduledAt']),
              pollOptions: (d['pollOptions'] as List? ?? const [])
                  .map((e) => '$e')
                  .toList(),
              pollVotes: {
                for (final e
                    in (d['pollVotes'] as Map? ?? const {}).entries)
                  '${e.key}': (e.value as num?)?.toInt() ?? -1,
              },
              reactions: {
                for (final e
                    in (d['reactions'] as Map? ?? const {}).entries)
                  '${e.key}': '${e.value}',
              },
              eventAt: _timestampToDate(d['eventAt']),
              eventLocation: d['eventLocation'] as String? ?? '',
            ),
          ),
        );
      _applySaved();
      notifyListeners();
    });
    _listen(gigRepository.watchPublicGigs(), (list) {
      final savedIds = gigs.where((g) => g.saved).map((g) => g.docId).toSet();
      gigs
        ..clear()
        ..addAll(
          list.map(
            (g) => TGig(
              stableIntId(g.id),
              g.title,
              g.category,
              g.price,
              g.description,
              g.ownerName.isEmpty ? 'Talaash user' : g.ownerName,
              saved: savedIds.contains(g.id),
              docId: g.id,
              ownerId: g.ownerId,
              imageUrl: g.imageUrl.isEmpty ? null : g.imageUrl,
              deliveryDays: g.deliveryDays,
              packages: g.effectivePackages,
              views: g.views,
              applicationsCount: g.applicationsCount,
              savesCount: g.savesCount,
            ),
          ),
        );
      _applySaved();
      loading = false;
      notifyListeners();
    });
    _listen(_projects.watchProjects(), (docs) {
      projects
        ..clear()
        ..addAll(
          docs.map(
            (d) => TProject(
              stableIntId(d['_id'] as String),
              d['title'] as String? ?? '',
              d['category'] as String? ?? 'Development',
              (d['budget'] as num?)?.toInt() ?? 0,
              d['description'] as String? ?? '',
              d['ownerName'] as String? ?? 'Talaash user',
              status: d['status'] as String? ?? 'Open',
              docId: d['_id'] as String,
              ownerId: d['ownerId'] as String?,
            ),
          ),
        );
      _applySaved();
      notifyListeners();
    });
    _listen(_users.watchUsers(), (docs) {
      final flags = {for (final m in members) m.uid: m};
      members
        ..clear()
        ..addAll(
          docs.where((d) => d['_id'] != uid).map((d) {
            final old = flags[d['_id']];
            return TMember(
              stableIntId(d['_id'] as String),
              d['name'] as String? ?? 'Talaash user',
              (d['skills'] as String?)?.trim().isNotEmpty == true
                  ? d['skills'] as String
                  : (d['role'] as String? ?? 'student'),
              (d['semester'] as num?)?.toInt() ?? 1,
              (d['rate'] as num?)?.toInt() ?? 0,
              connected: old?.connected ?? false,
              shortlisted: old?.shortlisted ?? false,
              blocked: old?.blocked ?? false,
              uid: d['_id'] as String,
              photoUrl: d['photoUrl'] as String?,
              verified: d['verified'] == true,
              verificationStatus: d['verificationStatus'] as String? ?? 'none',
              companyStatus: d['companyStatus'] as String? ?? '',
              followers: (d['followers'] as num?)?.toInt() ?? 0,
              following: (d['following'] as num?)?.toInt() ?? 0,
              profileViews: (d['profileViews'] as num?)?.toInt() ?? 0,
              endorsements: (d['endorsements'] as num?)?.toInt() ?? 0,
              premium: _premiumFromDoc(d),
              // Real profile fields so feed role filters and profile
              // sections never guess (see TMember doc).
              role: d['role'] as String? ?? '',
              discoverable: d['discoverable'] as bool? ?? true,
              about: d['about'] as String? ?? '',
              headline: d['headline'] as String? ?? '',
              university: d['university'] as String? ?? '',
              location: d['location'] as String? ?? '',
              verificationMethod: d['verificationMethod'] as String? ?? '',
              company: d['company'] as String? ?? '',
              businessType: d['businessType'] as String? ?? '',
              industry: d['industry'] as String? ?? '',
              city: d['city'] as String? ?? '',
              degree: d['degree'] as String? ?? '',
              rollNumber: d['rollNumber'] as String? ?? '',
              studentCardUrl: d['studentCardUrl'] as String? ?? '',
              studentCardPath: d['studentCardPath'] as String? ?? '',
              verificationRequestedAt: _timestampToDate(
                d['verificationRequestedAt'],
              ),
              accountCreatedAt: _timestampToDate(d['createdAt']),
              // Email/phone are private docs, loaded on demand
              // by loadMemberContact under the owner's privacy.
              email: old?.email ?? '',
              education: profileEntriesFrom(d['education']),
              certificates: profileEntriesFrom(d['certificates']),
              achievements: profileEntriesFrom(d['achievements']),
              cgpa: (d['cgpa'] as num?)?.toDouble(),
              skillsText: d['skills'] as String? ?? '',
              projects: profileEntriesFrom(d['projects']),
              internships: profileEntriesFrom(d['internships']),
              companyId: d['companyId'] as String? ?? '',
              companyName: d['companyName'] as String? ?? '',
              companyRole: d['companyRole'] as String? ?? '',
              coverUrl: d['coverUrl'] as String? ?? '',
              username: d['username'] as String? ?? '',
              openToWork: d['openToWork'] == true,
              openTo: sanitizeOpenTo(d['openTo']),
              openToNote: d['openToNote'] as String? ?? '',
              services: profileEntriesFrom(d['services']),
              experience: profileEntriesFrom(d['experience']),
              interests: interestsFrom(d['interests']),
              contactPrivacy: ContactPrivacy.fromValue(
                d['contactPrivacy'],
              ).value,
              phone: old?.phone ?? '',
              showPhone: d['showPhone'] == true,
              searchAppearances: (d['searchAppearances'] as num?)?.toInt() ?? 0,
              featured: profileEntriesFrom(d['featured']),
              birthdayMonth: (d['birthdayMonth'] as num?)?.toInt(),
              birthdayDay: (d['birthdayDay'] as num?)?.toInt(),
              showBirthday: d['showBirthday'] == true,
              affiliationChangedAt: _timestampToDate(
                d['affiliationChangedAt'],
              ),
              lastActiveAt: _timestampToDate(d['lastActiveAt']),
              connectionState: old?.connectionState ?? 'none',
            );
          }),
        );
      _applyRelations();
      _applyRatings();
      _applySellerLevels();
      notifyListeners();
    });
    _listen(
      WatchMyApplications(applicationRepository)(uid),
      (list) => _mergeApplications(list, mine: true),
    );
    _listen(
      WatchReceivedApplications(applicationRepository)(uid),
      (list) => _mergeApplications(list, mine: false),
    );
    _listen(_notifications.watchNotifications(uid), (docs) {
      alerts
        ..clear()
        ..addAll(docs.map((d) => d['title'] as String? ?? ''));
      notifyListeners();
    });
    _listen(_portfolioRepo.watchPortfolio(uid), (docs) {
      portfolio.clear();
      portfolioDetails.clear();
      portfolioImages.clear();
      _portfolioDocIds.clear();
      for (final d in docs) {
        final title = d['title'] as String? ?? '';
        if (title.isEmpty) continue;
        portfolio.add(title);
        portfolioDetails[title] = d['description'] as String? ?? '';
        portfolioImages[title] = d['imageUrl'] as String? ?? '';
        _portfolioDocIds[title] = d['_id'] as String;
      }
      notifyListeners();
    });
    _listen(_saved.watchSaved(uid), (docs) {
      _savedDocKeys
        ..clear()
        ..addAll(docs.map((d) => '${d['type']}_${d['targetId']}'));
      _applySaved();
      notifyListeners();
    });
    _listen(_saved.watchRelations(uid), (docs) {
      _relations
        ..clear()
        ..addEntries(docs.map((d) => MapEntry(d['_id'] as String, d)));
      _applyRelations();
      notifyListeners();
    });
    _listen(_watchConnections(uid), (docs) {
      _connectionDocs
        ..clear()
        ..addEntries(
          docs.map((d) {
            final from = d['fromId'] as String? ?? '';
            final to = d['toId'] as String? ?? '';
            return MapEntry(from == uid ? to : from, d);
          }),
        );
      _applyConnections();
      notifyListeners();
    });
    _listen(WatchThreads(messageRepository)(uid), (threads) {
      chatThreads
        ..clear()
        ..addAll(
          threads.map(
            (t) => TChatThread(
              t.id,
              t.otherName(uid),
              t.lastMessage,
              otherUid: t.otherUid(uid).isEmpty ? null : t.otherUid(uid),
              unreadCount: t.unreadFor(uid),
              blockedByMe: t.blockedByMe(uid),
              blocked: t.isBlocked,
              otherTyping: t.otherTyping(uid),
            ),
          ),
        );
      notifyListeners();
    });
    _listen(_reviewsRepo.watchReviews(), (list) {
      reviews
        ..clear()
        ..addAll(list);
      _applyRatings();
      notifyListeners();
    });
    _listen(_product.watchEndorsementsFor(uid), (docs) {
      endorsements
        ..clear()
        ..addAll(docs.map(_toEndorsement));
      notifyListeners();
    });
    _listen(_product.watchFollowingStates(uid), (states) {
      followingIds = states.keys.toSet();
      myFollowing = followingIds.length;
      mutedAuthorIds = {
        for (final e in states.entries)
          if (e.value) e.key,
      };
      for (final m in members) {
        m.followingByMe = m.uid != null && states.containsKey(m.uid);
        m.mutedByMe = m.uid != null && states[m.uid] == true;
      }
      notifyListeners();
    });
    _listen(_product.watchFollowerStates(uid), (states) {
      myFollowerIds = states.keys.toSet();
      mutedFollowerIds = {
        for (final e in states.entries)
          if (e.value) e.key,
      };
      // Real follower count from the follows collection itself
      // (muted followers still follow).
      myFollowers = states.length;
      notifyListeners();
    });
    _listen(_product.watchMyPremium(uid), (docs) {
      premiumSubscriptions
        ..clear()
        ..addAll(docs.map(_toPremium));
      notifyListeners();
    });
    _listen(_reports.watchReports(), (docs) {
      reports
        ..clear()
        ..addAll(
          docs.map(
            (d) => TReport(
              stableIntId(d['_id'] as String),
              d['topic'] as String? ?? 'Report',
              resolved: d['resolved'] == true || d['status'] == 'resolved',
              docId: d['_id'] as String,
              reporterId: d['reporterId'] as String?,
              targetType: d['targetType'] as String? ?? '',
              targetId: d['targetId'] as String? ?? '',
              createdAt: _timestampToDate(d['createdAt']),
              postId: d['postId'] as String? ?? '',
              reason: d['reason'] as String? ?? '',
              status:
                  d['status'] as String? ??
                  (d['resolved'] == true ? 'resolved' : 'pending'),
            ),
          ),
        );
      notifyListeners();
    });
  }

  final Set<String> _savedDocKeys = {};
  final Map<String, Map<String, dynamic>> _relations = {};

  void _applySaved() {
    hiddenPostIds = {
      for (final key in _savedDocKeys)
        if (key.startsWith('hidden_')) key.substring('hidden_'.length),
    };
    for (final p in posts) {
      p.saved = _savedDocKeys.contains('post_${p.docId}');
    }
    for (final g in gigs) {
      g.saved = _savedDocKeys.contains('gig_${g.docId}');
    }
    savedProjects
      ..clear()
      ..addAll(
        projects
            .where((p) => _savedDocKeys.contains('project_${p.docId}'))
            .map((p) => p.id),
      );
  }

  void _applyRelations() {
    for (final m in members) {
      final rel = _relations[m.uid];
      if (rel != null) {
        m.shortlisted = rel['shortlisted'] == true;
        m.blocked = rel['blocked'] == true;
        // Legacy one-way connection flag still counts until the
        // pair has a real connections/{pairId} document.
        if (!_connectionDocs.containsKey(m.uid)) {
          m.connected = rel['connected'] == true;
          m.connectionState = m.connected ? 'connected' : 'none';
        }
      }
    }
    _applyConnections();
  }

  Stream<List<Map<String, dynamic>>> _watchConnections(String uid) {
    try {
      return FirebaseFirestore.instance
          .collection('connections')
          .where('participants', arrayContains: uid)
          .snapshots()
          .map(
            (snap) => [
              for (final doc in snap.docs) {'_id': doc.id, ...doc.data()},
            ],
          );
    } catch (_) {
      return const Stream.empty();
    }
  }

  /// Connection state per member from connections/{pairId}:
  /// accepted = connected, pending from me = pending_sent,
  /// pending to me = pending_received.
  void _applyConnections() {
    for (final m in members) {
      final doc = _connectionDocs[m.uid];
      if (doc == null) continue;
      final status = doc['status'] as String? ?? '';
      if (status == 'accepted') {
        m.connected = true;
        m.connectionState = 'connected';
      } else if (status == 'pending') {
        m.connected = false;
        m.connectionState = doc['fromId'] == _uid
            ? 'pending_sent'
            : 'pending_received';
      }
    }
  }

  /// Invitations waiting for my answer / sent by me (real docs).
  List<TMember> get receivedInvitations => members
      .where((m) => m.connectionState == 'pending_received' && !m.blocked)
      .toList();
  List<TMember> get sentInvitations => members
      .where((m) => m.connectionState == 'pending_sent' && !m.blocked)
      .toList();

  TApplication _toTApplication(Application a) => TApplication(
    stableIntId(a.targetId),
    a.applicantId == _uid ? 0 : stableIntId(a.applicantId),
    a.message,
    status: a.status,
    docId: a.id,
    targetType: a.targetType,
    targetTitle: a.targetTitle,
    applicantId: a.applicantId,
    ownerId: a.ownerId,
    applicantName: a.applicantName,
    paymentStatus: a.paymentStatus,
    amount: a.amount,
    paymentMethod: a.paymentMethod,
    paymentNumber: a.paymentNumber,
    tid: a.tid,
    screenshotUrl: a.screenshotUrl,
    submittedBy: a.submittedBy,
    submittedAt: a.submittedAt,
    verifiedBy: a.verifiedBy,
    verifiedAt: a.verifiedAt,
    rejectionNote: a.rejectionNote,
    packageName: a.packageName,
    packagePrice: a.packagePrice,
    disputeStatus: a.disputeStatus,
    disputeBy: a.disputeBy,
    disputeReason: a.disputeReason,
    disputeResolutionNote: a.disputeResolutionNote,
    cv: a.cv,
  );

  final Map<String, TApplication> _myApps = {};
  final Map<String, TApplication> _receivedApps = {};
  void _mergeApplications(List<Application> list, {required bool mine}) {
    final target = mine ? _myApps : _receivedApps;
    target
      ..clear()
      ..addEntries(list.map((a) => MapEntry(a.id, _toTApplication(a))));
    applications
      ..clear()
      ..addAll({..._receivedApps, ..._myApps}.values);
    gigApplications
      ..clear()
      ..addEntries(
        _myApps.values
            .where((a) => a.targetType == 'gig')
            .map((a) => MapEntry(a.projectId, a.message)),
      );
    _applySellerLevels();
    notifyListeners();
    unawaited(_refreshPayoutStatuses());
  }

  /// The Application entity does not carry payout fields, so read
  /// them for released escrows directly (few docs, participants only).
  Future<void> _refreshPayoutStatuses() async {
    if (_uid == null) return;
    for (final a in applications) {
      if (a.docId == null || a.paymentStatus != 'released') continue;
      if (payoutStatusByApplication.containsKey(a.docId)) continue;
      try {
        final doc = await FirebaseFirestore.instance
            .collection('applications')
            .doc(a.docId!)
            .get();
        final status = doc.data()?['payoutStatus'] as String?;
        if (status != null) {
          payoutStatusByApplication[a.docId!] = status;
          notifyListeners();
        }
      } catch (_) {}
    }
  }

  Future<void> _loadProfile(String uid) async {
    try {
      final profile = await _users.fetchProfile(uid);
      if (profile == null || _uid != uid) return;
      name = profile['name'] as String? ?? name;
      final legacyEmail = profile['email'] as String? ?? '';
      if (legacyEmail.isNotEmpty) email = legacyEmail;
      role = profile['role'] as String? ?? role;
      about = profile['about'] as String? ?? about;
      skills = profile['skills'] as String? ?? skills;
      university = profile['university'] as String? ?? university;
      blockedUsers = List<String>.from(
        profile['blockedUsers'] as List? ?? const [],
      ).toSet();
      semester = (profile['semester'] as num?)?.toInt() ?? semester;
      discoverable = profile['discoverable'] as bool? ?? discoverable;
      photoUrl = profile['photoUrl'] as String? ?? photoUrl;
      myVerified = profile['verified'] == true;
      myVerificationStatus = profile['verificationStatus'] as String? ?? 'none';
      myVerificationMethod = profile['verificationMethod'] as String? ?? '';
      degree = profile['degree'] as String? ?? degree;
      rollNumber = profile['rollNumber'] as String? ?? rollNumber;
      studentCardUrl = profile['studentCardUrl'] as String? ?? studentCardUrl;
      studentCardPath =
          profile['studentCardPath'] as String? ?? studentCardPath;
      rollClaimId = profile['rollClaimId'] as String? ?? rollClaimId;
      company = profile['company'] as String? ?? company;
      businessType = profile['businessType'] as String? ?? businessType;
      industry = profile['industry'] as String? ?? industry;
      city = profile['city'] as String? ?? city;
      verificationRejectionReason =
          profile['verificationRejectionReason'] as String? ?? '';
      myCompanyStatus = profile['companyStatus'] as String? ?? myCompanyStatus;
      myCompanyRejectionReason =
          profile['companyRejectionReason'] as String? ?? '';
      premiumWaitlist = profile['premiumWaitlist'] == true;
      myFollowers = (profile['followers'] as num?)?.toInt() ?? 0;
      myFollowing = (profile['following'] as num?)?.toInt() ?? 0;
      myProfileViews = (profile['profileViews'] as num?)?.toInt() ?? 0;
      myEndorsements = (profile['endorsements'] as num?)?.toInt() ?? 0;
      education = profileEntriesFrom(profile['education']);
      certificates = profileEntriesFrom(profile['certificates']);
      achievements = profileEntriesFrom(profile['achievements']);
      cgpa = (profile['cgpa'] as num?)?.toDouble();
      location = profile['location'] as String? ?? location;
      gender = profile['gender'] as String? ?? '';
      province = profile['province'] as String? ?? '';
      profileProjects = profileEntriesFrom(profile['projects']);
      internships = profileEntriesFrom(profile['internships']);
      companyId = profile['companyId'] as String? ?? '';
      companyName = profile['companyName'] as String? ?? '';
      companyRole = profile['companyRole'] as String? ?? '';
      headline = profile['headline'] as String? ?? headline;
      coverUrl = profile['coverUrl'] as String? ?? '';
      username = profile['username'] as String? ?? '';
      openToWork = profile['openToWork'] == true;
      openTo = sanitizeOpenTo(profile['openTo']);
      openToNote = profile['openToNote'] as String? ?? '';
      services = profileEntriesFrom(profile['services']);
      experience = profileEntriesFrom(profile['experience']);
      interests = interestsFrom(profile['interests']);
      contactPrivacy = ContactPrivacy.fromValue(
        profile['contactPrivacy'],
      ).value;
      final legacyPhone = profile['phone'] as String? ?? '';
      phone = legacyPhone;
      showPhone = profile['showPhone'] == true;
      // Migration: move legacy public email/phone into private
      // docs and clear the public fields, then read private values.
      unawaited(_migrateAndLoadContact(uid, legacyEmail, legacyPhone));
      mySearchAppearances =
          (profile['searchAppearances'] as num?)?.toInt() ?? 0;
      featured = profileEntriesFrom(profile['featured']);
      birthdayMonth = (profile['birthdayMonth'] as num?)?.toInt();
      birthdayDay = (profile['birthdayDay'] as num?)?.toInt();
      showBirthday = profile['showBirthday'] == true;
      dismissedPeople = (profile['dismissedPeople'] as List? ?? const [])
          .map((e) => '$e')
          .toSet();
      dismissedOpportunities =
          (profile['dismissedOpportunities'] as List? ?? const [])
              .map((e) => '$e')
              .toSet();
      oppPreferredTypes = (profile['oppPreferredTypes'] as List? ?? const [])
          .map((e) => '$e')
          .toList();
      oppPreferredCity = profile['oppPreferredCity'] as String? ?? '';
      oppAlerts = profile['oppAlerts'] == true;
      mutedChatUids = (profile['mutedChatUids'] as List? ?? const [])
          .map((e) => '$e')
          .toSet();
      hiddenChatUids = (profile['hiddenChatUids'] as List? ?? const [])
          .map((e) => '$e')
          .toSet();
      // Real presence stamp for Messaging (silent best-effort).
      unawaited(
        _users
            .updateProfile(uid, {
              'lastActiveAt': FieldValue.serverTimestamp(),
            })
            .then((_) {}, onError: (_) {}),
      );
      premiumUntil = _timestampToDate(profile['premiumUntil']);
      if (role == 'admin') {
        _watchAdminPayments();
        _watchAdminProduct();
      }
      notifyListeners();
      unawaited(_loadPayout(uid));
    } catch (_) {
      loading = false;
      loadError = 'Your profile could not be loaded.';
      notifyListeners();
    }
  }

  /// Admin-only stream of payments awaiting verification. Started
  /// after the profile confirms role == 'admin' (assigned manually in
  /// Firebase Console: users/{uid}.role = 'admin'); firestore.rules
  /// rejects this query for everyone else.
  Future<void> _migrateAndLoadContact(
    String uid,
    String legacyEmail,
    String legacyPhone,
  ) async {
    try {
      if (legacyEmail.isNotEmpty || legacyPhone.isNotEmpty) {
        await _users.savePrivateContact(
          uid,
          email: legacyEmail.isEmpty ? null : legacyEmail,
          phone: legacyPhone.isEmpty ? null : legacyPhone,
        );
        await _users.updateProfile(uid, {'email': '', 'phone': ''});
      }
      final contact = await _users.fetchPrivateDoc(uid, 'contact');
      final phoneDoc = await _users.fetchPrivateDoc(uid, 'phone');
      if (_uid != uid) return;
      final privateEmail = contact?['email'] as String? ?? '';
      if (privateEmail.isNotEmpty) email = privateEmail;
      phone = phoneDoc?['phone'] as String? ?? phone;
      notifyListeners();
    } catch (_) {}
  }

  final Set<String> _contactLoadedFor = {};

  /// Loads a member's email/phone from their private docs. Rules
  /// deny the read when the owner's contactPrivacy (and showPhone
  /// for phone) does not allow this viewer; denial just leaves the
  /// fields empty.
  Future<void> loadMemberContact(TMember m) async {
    final uid = m.uid;
    if (uid == null || uid.isEmpty || !_contactLoadedFor.add(uid)) return;
    try {
      final contact = await _users.fetchPrivateDoc(uid, 'contact');
      m.email = contact?['email'] as String? ?? m.email;
    } catch (_) {}
    try {
      final phoneDoc = await _users.fetchPrivateDoc(uid, 'phone');
      m.phone = phoneDoc?['phone'] as String? ?? m.phone;
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _loadPayout(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('private')
          .doc('payout')
          .get();
      final data = doc.data();
      if (data == null || _uid != uid) return;
      payoutNumber = data['payoutNumber'] as String? ?? '';
      payoutMethod = data['payoutMethod'] as String? ?? 'jazzcash';
      notifyListeners();
    } catch (_) {
      // No payout doc yet (or rules not deployed): card prompts to add.
    }
  }

  void _watchAdminPayments() {
    if (_adminPaymentsWatching) return;
    _adminPaymentsWatching = true;
    _listen(applicationRepository.watchPendingVerification(), (list) {
      pendingVerificationPayments
        ..clear()
        ..addAll(list.map(_toTApplication));
      notifyListeners();
    });
  }

  /// Background remote write. Failures are SURFACED via
  /// [lastWriteError] (and the optimistic change rolled back when a
  /// [rollback] is given) instead of swallowed, so the UI cannot keep
  /// showing a success the server rejected.
  void _write(
    Future<void> future, {
    void Function()? rollback,
    bool silent = false,
  }) {
    unawaited(
      future
          .then((_) {
            if (!silent && lastWriteError != null) {
              lastWriteError = null;
              notifyListeners();
            }
          })
          .catchError((Object e) {
            rollback?.call();
            // Background sync (counters, notifications) must never
            // banner over the screen the user is looking at.
            if (!silent) {
              lastWriteError = e.toString().contains('permission-denied')
                  ? 'This change could not be saved. Please try again.'
                  : 'A change could not be saved. Please try again.';
            }
            notifyListeners();
          }),
    );
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    unawaited(_authSub?.cancel() ?? Future.value());
    _cancelSubs();
    super.dispose();
  }

  int nextId() => _next++;
  void setRole(String next) {
    role = next;
    refresh();
  }

  void login(String value, String nextRole) {
    email = value;
    role = nextRole;
    signedIn = true;
    final uid = authRepository.currentUid;
    if (uid != null && _uid != uid) {
      _uid = uid;
      _hydrate(uid);
    }
    refresh();
  }

  void editProfile(
    String nextName,
    String nextAbout,
    String nextSkills,
    int nextSemester, {
    String? nextPhotoUrl,
    List<ProfileEntry>? nextEducation,
    List<ProfileEntry>? nextCertificates,
    List<ProfileEntry>? nextAchievements,
    String? nextUniversity,
    String? nextDegree,
    double? nextCgpa,
    bool clearCgpa = false,
    List<ProfileEntry>? nextProjects,
    List<ProfileEntry>? nextInternships,
    String? nextCompanyId,
    String? nextCompanyName,
    String? nextCompanyRole,
    String? nextGender,
    String? nextProvince,
    String? nextCity,
    String? nextHeadline,
    List<ProfileEntry>? nextServices,
    List<ProfileEntry>? nextExperience,
    List<String>? nextInterests,
    String? nextContactPrivacy,
    String? nextPhone,
    bool? nextShowPhone,
  }) {
    name = nextName;
    about = nextAbout;
    skills = nextSkills;
    semester = nextSemester;
    if (nextPhotoUrl != null && nextPhotoUrl.isNotEmpty)
      photoUrl = nextPhotoUrl;
    if (nextEducation != null) education = nextEducation;
    if (nextCertificates != null) certificates = nextCertificates;
    if (nextAchievements != null) achievements = nextAchievements;
    // A student-card account's institute is part of its claimed
    // identity (rollClaims): it only changes through a fresh
    // verification submit, never silently via Edit Profile.
    // firestore.rules enforces the same line.
    if (nextUniversity != null &&
        myVerificationMethod == StudentVerification.methodCard &&
        RollClaim.normalizeInstitute(nextUniversity) !=
            RollClaim.normalizeInstitute(university)) {
      nextUniversity = null;
      lastWriteError =
          'To change your institute, please submit your student card again.';
    }
    if (nextUniversity != null) university = nextUniversity;
    if (nextDegree != null) degree = nextDegree;
    if (clearCgpa) cgpa = null;
    if (nextCgpa != null) cgpa = nextCgpa;
    if (nextProjects != null) profileProjects = nextProjects;
    if (nextInternships != null) internships = nextInternships;
    final affiliationChanged =
        (nextCompanyId != null && nextCompanyId != companyId) ||
        (nextCompanyRole != null && nextCompanyRole != companyRole);
    if (nextCompanyId != null) companyId = nextCompanyId;
    if (nextCompanyName != null) companyName = nextCompanyName;
    if (nextCompanyRole != null) companyRole = nextCompanyRole;
    if (nextGender != null) gender = nextGender;
    if (nextProvince != null) province = nextProvince;
    if (nextCity != null) city = nextCity;
    if (nextHeadline != null) headline = nextHeadline;
    if (nextServices != null) services = nextServices;
    if (nextExperience != null) experience = nextExperience;
    if (nextInterests != null) interests = nextInterests;
    if (nextContactPrivacy != null) {
      contactPrivacy = ContactPrivacy.fromValue(nextContactPrivacy).value;
    }
    if (nextPhone != null) phone = nextPhone;
    if (nextShowPhone != null) showPhone = nextShowPhone;
    final uid = _uid;
    if (uid != null) {
      if (nextPhone != null) {
        _write(_users.savePrivateContact(uid, phone: nextPhone));
      }
      _write(
        _users.updateProfile(uid, {
          'name': nextName,
          'about': nextAbout,
          'skills': nextSkills,
          'semester': nextSemester,
          'photoUrl': photoUrl,
          if (nextEducation != null)
            'education': [for (final e in nextEducation) e.toMap()],
          if (nextCertificates != null)
            'certificates': [for (final e in nextCertificates) e.toMap()],
          if (nextAchievements != null)
            'achievements': [for (final e in nextAchievements) e.toMap()],
          if (nextUniversity != null) 'university': nextUniversity,
          if (nextDegree != null) 'degree': nextDegree,
          if (clearCgpa || nextCgpa != null) 'cgpa': cgpa,
          if (nextProjects != null)
            'projects': [for (final e in nextProjects) e.toMap()],
          if (nextInternships != null)
            'internships': [for (final e in nextInternships) e.toMap()],
          if (nextCompanyId != null) 'companyId': nextCompanyId,
          if (nextCompanyName != null) 'companyName': nextCompanyName,
          if (nextCompanyRole != null) 'companyRole': nextCompanyRole,
          // Job-change catch-up stamp (only on a real change to a
          // real affiliation, never on every profile save).
          if (affiliationChanged && companyId.isNotEmpty)
            'affiliationChangedAt': FieldValue.serverTimestamp(),
          if (nextGender != null) 'gender': nextGender,
          if (nextProvince != null) 'province': nextProvince,
          if (nextCity != null) 'city': nextCity,
          if (nextHeadline != null) 'headline': nextHeadline,
          if (nextServices != null)
            'services': [for (final e in nextServices) e.toMap()],
          if (nextExperience != null)
            'experience': [for (final e in nextExperience) e.toMap()],
          if (nextInterests != null) 'interests': nextInterests,
          if (nextContactPrivacy != null) 'contactPrivacy': contactPrivacy,
          if (nextShowPhone != null) 'showPhone': nextShowPhone,
        }),
      );
    }
    refresh();
  }

  /// Saves the uploaded cover banner URL ('' removes it and the
  /// branded gradient shows again).
  void setCoverUrl(String url) {
    coverUrl = url;
    final uid = _uid;
    if (uid != null) _write(_users.updateProfile(uid, {'coverUrl': url}));
    refresh();
  }

  /// Open-to-work toggle + chosen options + optional note.
  void setOpenTo({required bool enabled, List<String>? options, String? note}) {
    openToWork = enabled;
    if (options != null) openTo = sanitizeOpenTo(options);
    if (note != null) openToNote = note.trim();
    final uid = _uid;
    if (uid != null) {
      _write(
        _users.updateProfile(uid, {
          'openToWork': openToWork,
          'openTo': openTo,
          'openToNote': openToNote,
        }),
      );
    }
    refresh();
  }

  /// Claims (or clears, with '') the public username. Uniqueness is
  /// checked against live profiles and reserved with a
  /// usernames/{username} claim document in the same batch, so two
  /// accounts cannot take the same name in a race. When the claim
  /// collection is not readable yet (rules not published) the
  /// profile field is still written after the uniqueness query —
  /// the next save after publish creates the claim. Returns an
  /// error message, or null on success.
  Future<String?> claimUsername(String raw) async {
    final next = normalizeUsername(raw);
    final error = usernameError(next);
    if (error != null) return error;
    final uid = _uid;
    if (next == username) return null;
    if (uid == null) {
      username = next;
      refresh();
      return null;
    }
    final db = FirebaseFirestore.instance;
    try {
      var newClaimHeldByMe = false;
      if (next.isNotEmpty) {
        final taken = await db
            .collection('users')
            .where('username', isEqualTo: next)
            .limit(2)
            .get();
        if (taken.docs.any((d) => d.id != uid)) {
          return 'That username is already taken.';
        }
        try {
          final claim = await db.collection('usernames').doc(next).get();
          if (claim.exists && claim.data()?['uid'] != uid) {
            return 'That username is already taken.';
          }
          newClaimHeldByMe = claim.exists;
        } on FirebaseException catch (e) {
          // Claim rules not published yet: the batch below will be
          // denied and the checked field write fallback takes over.
          if (e.code != 'permission-denied') rethrow;
        }
      }
      final batch = db.batch();
      if (username.isNotEmpty && username != next) {
        // Only delete an old claim that really exists and is mine:
        // deleting a missing document fails the rules check and
        // would sink the whole batch.
        try {
          final oldClaim = await db
              .collection('usernames')
              .doc(username)
              .get();
          if (oldClaim.exists && oldClaim.data()?['uid'] == uid) {
            batch.delete(db.collection('usernames').doc(username));
          }
        } on FirebaseException catch (e) {
          if (e.code != 'permission-denied') rethrow;
        }
      }
      if (next.isNotEmpty && !newClaimHeldByMe) {
        batch.set(db.collection('usernames').doc(next), {
          'uid': uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      batch.set(db.collection('users').doc(uid), {
        'username': next,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      try {
        await batch.commit();
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied') rethrow;
        // Claim rules not published yet: keep the checked field
        // write so the feature works; claim lands on a later save.
        await _users.updateProfile(uid, {'username': next});
      }
      username = next;
      refresh();
      return null;
    } catch (_) {
      return 'Could not save the username. Check your connection and try again.';
    }
  }

  /// Counts one feed impression per post per viewer session, never
  /// for my own posts. Called by home/feed with the posts actually
  /// rendered; the counter only moves +1 per write (rules).
  void recordPostImpressions(Iterable<TPost> visible) {
    final uid = _uid;
    if (uid == null) return;
    for (final post in visible) {
      final docId = post.docId;
      if (docId == null || post.ownerId == null || post.ownerId == uid) {
        continue;
      }
      if (!_impressedPostsSession.add(docId)) continue;
      post.impressions += 1;
      unawaited(
        _product.recordPostImpression(docId).then((_) {}, onError: (_) {}),
      );
    }
  }

  /// Counts one search appearance per person per searcher per day
  /// when they show up in my people-search results (never myself).
  void recordSearchAppearances(Iterable<TMember> results) {
    final uid = _uid;
    if (uid == null) return;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    for (final member in results) {
      final target = member.uid;
      if (target == null || target == uid) continue;
      if (!_searchAppearancesToday.add('${target}_$today')) continue;
      member.searchAppearances += 1;
      unawaited(
        _product.recordSearchAppearance(target).then((_) {}, onError: (_) {}),
      );
    }
  }

  // Not-found returns null — never a wrong first item. Callers show
  // an "unavailable" state instead of somebody else's content.
  TPost? post(int? id) {
    for (final p in posts) {
      if (p.id == id) return p;
    }
    return null;
  }

  TGig? gig(int? id) {
    for (final g in gigs) {
      if (g.id == id) return g;
    }
    return null;
  }

  TProject? project(int? id) {
    for (final p in projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  TMember? member(int? id) {
    for (final m in members) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// True when [p] is mine: by uid when known, else (local/legacy
  /// posts without an owner id) by author name.
  bool isOwnPost(TPost p) =>
      p.ownerId != null ? p.ownerId == _uid : p.author == name;

  /// Resolved author role for feed filters: the role stored on the
  /// post, else my role / the author's live profile role, else ''
  /// (unknown — never guessed).
  String postAuthorRole(TPost p) {
    if (p.authorRole.isNotEmpty) return p.authorRole;
    if (isOwnPost(p)) return role;
    for (final m in members) {
      if (m.uid != null && m.uid == p.ownerId) return m.role;
    }
    return '';
  }

  /// Discoverable company pages: client accounts with a real
  /// profile. Sorted by real follower count, then name.
  List<TMember> get companies {
    final list =
        members
            .where((m) => m.role == 'client' && m.discoverable && !m.blocked)
            .toList()
          ..sort((a, b) {
            final byFollowers = b.followers.compareTo(a.followers);
            return byFollowers != 0
                ? byFollowers
                : companyDisplayName(
                    a.company,
                    a.name,
                  ).compareTo(companyDisplayName(b.company, b.name));
          });
    return list;
  }

  /// People who affiliated themselves with a company page.
  List<TMember> companyPeople(String companyUid) =>
      members.where((m) => m.companyId == companyUid && !m.blocked).toList();

  /// My profile as a CV (one-click apply text + snapshot).
  String myCvText({String note = ''}) => cvSummary(
    name: name,
    university: university,
    degree: degree,
    semester: semester,
    cgpa: cgpa,
    skills: skills,
    projects: profileProjects
        .map((e) => (title: e.title, detail: e.detail, year: e.year))
        .toList(),
    internships: internships
        .map((e) => (title: e.title, detail: e.detail, year: e.year))
        .toList(),
    affiliation: affiliationLabel,
    note: note,
  );

  Map<String, dynamic> myCvSnapshot() => cvSnapshot(
    name: name,
    university: university,
    degree: degree,
    semester: semester,
    cgpa: cgpa,
    skills: skills,
    projects: profileProjects
        .map((e) => (title: e.title, detail: e.detail, year: e.year))
        .toList(),
    internships: internships
        .map((e) => (title: e.title, detail: e.detail, year: e.year))
        .toList(),
    affiliation: affiliationLabel,
  );

  /// Company post/project -> followers get a notification, at most
  /// FollowerThrottle.maxPerDay per follower per day, and never
  /// when the follower muted this author. Slots are claimed in a
  /// transaction on the author's private counter document before
  /// anything is sent. Cap keeps one publish fanning out forever.
  void _notifyFollowers(String title, {String route = '/companies'}) {
    final authorId = _uid;
    if (role != 'client' || authorId == null) return;
    unawaited(() async {
      try {
        final allowed = await _notifications.claimFollowerNotificationSlots(
          authorId: authorId,
          followerIds: myFollowerIds.take(200),
          mutedFollowerIds: mutedFollowerIds,
        );
        for (final followerId in allowed) {
          _notify(followerId, title, route: route, type: 'follower_update');
        }
      } catch (e) {
        lastWriteError = 'Follower notifications could not be sent: $e';
        notifyListeners();
      }
    }());
  }

  /// Publish checks that need no upload. The post editor runs this
  /// BEFORE uploading a photo, so a rejected post never leaves an
  /// orphaned image on the media host (unsigned Cloudinary uploads
  /// cannot be deleted from the client afterwards).
  String? postPublishError(String text) {
    if (!canInteract) return verificationBanner;
    if (text.trim().length > Limits.description) {
      return 'Post cannot be longer than ${Limits.description} characters.';
    }
    return postSpamError(
      text,
      recentOwnTexts: posts.where(isOwnPost).map((p) => p.text),
      lastOwnPostAt: _lastOwnPostAt,
      checkRateLimit: _uid != null,
    );
  }

  /// Publishes a post after the client-side spam checks
  /// (duplicate / link dump / rate limit). Returns a user-facing
  /// error and publishes nothing when a check fails, else null.
  /// The rate limit only applies to real signed-in publishing.
  String? createPost(
    String text,
    String kind, {
    Uint8List? mediaBytes,
    String? mediaName,
    String? mediaUrl,
    String audience = 'anyone',
    DateTime? scheduledAt,
    List<String> pollOptions = const [],
    DateTime? eventAt,
    String eventLocation = '',
  }) {
    final error = postPublishError(text);
    if (error != null) return error;
    final local = TPost(
      nextId(),
      name,
      text.trim(),
      kind: kind,
      mediaBytes: mediaBytes,
      mediaName: mediaName,
      mediaUrl: mediaUrl,
      ownerId: _uid,
      authorRole: role,
      createdAt: DateTime.now(),
      audience: audience,
      scheduledAt: scheduledAt,
      pollOptions: pollOptions,
      eventAt: eventAt,
      eventLocation: eventLocation,
    );
    posts.insert(0, local);
    _lastOwnPostAt = DateTime.now();
    final uid = _uid;
    if (uid != null) {
      _write(
        _posts
            .createPost(
              authorId: uid,
              authorName: name,
              text: text.trim(),
              kind: kind,
              mediaName: mediaName,
              mediaUrl: mediaUrl,
              authorRole: role,
              audience: audience,
              scheduledAt: scheduledAt,
              pollOptions: pollOptions,
              eventAt: eventAt,
              eventLocation: eventLocation,
            )
            .then((id) {
              local.docId = id;
            }),
      );
      _notify(
        uid,
        scheduledAt != null && scheduledAt.isAfter(DateTime.now())
            ? 'Your $kind is scheduled'
            : 'Your $kind was published',
        route: '/student_home',
        type: 'post_published',
      );
      _notifyMentions(text.trim());
      _notifyFollowers(
        '$companyDisplayNameValue published a new post',
        route: '/company_page',
      );
    }
    refresh();
    return null;
  }

  /// Edits my own post's text/kind. Returns a user-facing error
  /// (not mine, or spam check) or null on success. Firestore rules
  /// independently reject edits by anyone but the author.
  String? editPost(TPost p, String text, String kind) {
    if (!isOwnPost(p)) return 'Only the author can edit this post.';
    final error = postSpamError(
      text,
      recentOwnTexts: posts
          .where((x) => isOwnPost(x) && x != p)
          .map((x) => x.text),
      checkRateLimit: false,
    );
    if (error != null) return error;
    final oldText = p.text, oldKind = p.kind, oldEditedAt = p.editedAt;
    p.text = text.trim();
    p.kind = kind;
    p.editedAt = DateTime.now();
    if (p.docId != null && _uid != null) {
      _write(
        _posts.updatePost(p.docId!, text: p.text, kind: kind),
        rollback: () {
          p.text = oldText;
          p.kind = oldKind;
          p.editedAt = oldEditedAt;
        },
      );
    }
    refresh();
    return null;
  }

  bool hasReportedPost(TPost p) {
    final id = p.docId;
    if (id == null) return false;
    if (_reportedPostIds.contains(id)) return true;
    return reports.any(
      (r) => r.reporterId == _uid && (r.postId == id || r.targetId == id),
    );
  }

  /// Files a pending report on someone else's post
  /// (reports/{id}: reporterId, postId, reason, status, createdAt).
  /// One report per post per user. Returns an error or null.
  String? reportPost(TPost p, String reason) {
    final uid = _uid;
    if (uid == null) return 'Please sign in again to report a post.';
    if (isOwnPost(p)) return 'You cannot report your own post.';
    if (p.docId == null)
      return 'This post is still publishing. Try again in a moment.';
    if (reason.trim().isEmpty) return 'Choose a reason for the report.';
    if (hasReportedPost(p)) {
      return 'You already reported this post. Our team will review it.';
    }
    _reportedPostIds.add(p.docId!);
    final local = TReport(
      nextId(),
      'Post report: ${reason.trim()}',
      reporterId: uid,
      targetType: 'post',
      targetId: p.docId!,
      postId: p.docId!,
      reason: reason.trim(),
      status: 'pending',
      createdAt: DateTime.now(),
    );
    reports.insert(0, local);
    _write(
      _reports
          .createPostReport(reporterId: uid, postId: p.docId!, reason: reason)
          .then((id) {
            local.docId = id;
          }),
    );
    refresh();
    return null;
  }

  /// @username mentions -> real mention notifications.
  void _notifyMentions(String text) {
    final uid = _uid;
    if (uid == null) return;
    for (final mention in extractMentions(text)) {
      final target = members
          .where((m) => m.username.toLowerCase() == mention)
          .firstOrNull;
      if (target?.uid != null && target!.uid != uid) {
        _notify(
          target.uid!,
          '$name mentioned you',
          route: '/explore_feed',
          type: 'mention',
        );
      }
    }
  }

  /// Reaction picker: sets my reaction type (like/celebrate/…)
  /// and keeps likedBy/likes in sync. Same type again removes it.
  void react(TPost p, String type) {
    if (!canInteract) {
      lastWriteError = verificationBanner;
      notifyListeners();
      return;
    }
    final uid = _uid;
    if (uid == null) return;
    final current = p.reactions[uid];
    if (current == type) {
      p.reactions.remove(uid);
      if (p.liked) toggleLike(p);
    } else {
      p.reactions[uid] = type;
      if (!p.liked) toggleLike(p);
    }
    if (p.docId != null) {
      _write(_posts.setReaction(p.docId!, uid, p.reactions[uid]));
    }
    refresh();
  }

  /// Poll vote: one vote per user, changeable.
  void votePoll(TPost p, int optionIndex) {
    final uid = _uid;
    if (uid == null || !canInteract) return;
    if (optionIndex < 0 || optionIndex >= p.pollOptions.length) return;
    p.pollVotes[uid] = optionIndex;
    if (p.docId != null) {
      _write(_posts.setPollVote(p.docId!, uid, optionIndex));
    }
    refresh();
  }

  /// Not interested: hides the post from my feed for good
  /// (users/{uid}/saved/hidden_{postId}).
  void hidePost(TPost p) {
    if (p.docId == null || _uid == null) return;
    hiddenPostIds = {...hiddenPostIds, p.docId!};
    _write(_saved.setSaved(_uid!, 'hidden', p.docId!, true));
    refresh();
  }

  /// Repost with thoughts: my words on top, original attributed.
  String? repostWithThoughts(TPost p, String thoughts) {
    final error = createPost(thoughts, 'Update');
    if (error != null) return error;
    final local = posts.first;
    local.repostOf = p.docId;
    local.originalAuthor = p.author;
    p.reposts += 1;
    if (p.docId != null) _write(_product.recordRepost(p.docId!));
    if (p.ownerId != null && p.ownerId != _uid) {
      _notify(
        p.ownerId!,
        '$name reposted your post',
        route: '/explore_feed',
        type: 'post_repost',
      );
    }
    refresh();
    return null;
  }

  /// Send a post to a person as a real chat message.
  Future<String?> sendPostToMember(TMember member, TPost p) async {
    final opened = await startChatWith(member);
    if (!opened || activeChatOtherUid != member.uid) {
      return 'Could not open the conversation.';
    }
    final link = p.docId == null
        ? ''
        : '\nhttps://$talaashPublicHost/feed/${p.docId}';
    return sendMessage('Shared a post by ${p.author}: ${p.text}$link');
  }

  /// Featured section save (post/article/link/media entries).
  void setFeatured(List<ProfileEntry> entries) {
    featured = entries.take(6).toList();
    final uid = _uid;
    if (uid != null) {
      _write(
        _users.updateProfile(uid, {
          'featured': [for (final e in featured) e.toMap()],
        }),
      );
    }
    refresh();
  }

  /// Decline a received invitation (deletes the pair document).
  void declineInvitation(TMember m) {
    final uid = _uid;
    if (uid == null || m.uid == null) return;
    m.connectionState = 'none';
    m.connected = false;
    _connectionDocs.remove(m.uid);
    _write(_deleteConnectionDoc(uid, m.uid!));
    refresh();
  }

  /// Opt-in birthday (month/day only) for Network catch-up.
  void setBirthday({int? month, int? day, required bool show}) {
    birthdayMonth = month;
    birthdayDay = day;
    showBirthday = show && month != null && day != null;
    final uid = _uid;
    if (uid != null) {
      _write(
        _users.updateProfile(uid, {
          'birthdayMonth': month,
          'birthdayDay': day,
          'showBirthday': showBirthday,
        }),
      );
    }
    refresh();
  }

  /// Dismiss a people-you-may-know suggestion for good.
  void dismissSuggestion(TMember m) {
    if (m.uid == null) return;
    dismissedPeople = {...dismissedPeople, m.uid!};
    final uid = _uid;
    if (uid != null) {
      _write(
        _users.updateProfile(uid, {
          'dismissedPeople': dismissedPeople.take(100).toList(),
        }),
      );
    }
    refresh();
  }

  /// Opportunity preferences + alerts toggle.
  void setOpportunityPrefs({
    required List<String> types,
    required String city,
    required bool alerts,
  }) {
    oppPreferredTypes = types;
    oppPreferredCity = city.trim();
    oppAlerts = alerts;
    final uid = _uid;
    if (uid != null) {
      _write(
        _users.updateProfile(uid, {
          'oppPreferredTypes': oppPreferredTypes,
          'oppPreferredCity': oppPreferredCity,
          'oppAlerts': oppAlerts,
        }),
      );
    }
    refresh();
  }

  void toggleSaveOpportunity(String opportunityId) {
    final uid = _uid;
    if (uid == null) return;
    final saved = savedOpportunityIds.contains(opportunityId);
    if (saved) {
      _savedDocKeys.remove('opportunity_$opportunityId');
    } else {
      _savedDocKeys.add('opportunity_$opportunityId');
    }
    _write(_saved.setSaved(uid, 'opportunity', opportunityId, !saved));
    refresh();
  }

  void dismissOpportunity(String opportunityId) {
    dismissedOpportunities = {...dismissedOpportunities, opportunityId};
    final uid = _uid;
    if (uid != null) {
      _write(
        _users.updateProfile(uid, {
          'dismissedOpportunities': dismissedOpportunities.take(100).toList(),
        }),
      );
    }
    refresh();
  }

  /// Mute/unmute a chat partner's notifications (my list only).
  void toggleMuteChat(String otherUid) {
    mutedChatUids = mutedChatUids.contains(otherUid)
        ? ({...mutedChatUids}..remove(otherUid))
        : {...mutedChatUids, otherUid};
    final uid = _uid;
    if (uid != null) {
      _write(
        _users.updateProfile(uid, {
          'mutedChatUids': mutedChatUids.take(100).toList(),
        }),
      );
    }
    refresh();
  }

  /// Delete a conversation from my inbox (hides it for me only;
  /// the other person keeps their copy). Reappears if I message
  /// them again.
  void hideConversation(String otherUid) {
    hiddenChatUids = {...hiddenChatUids, otherUid};
    final uid = _uid;
    if (uid != null) {
      _write(
        _users.updateProfile(uid, {
          'hiddenChatUids': hiddenChatUids.take(100).toList(),
        }),
      );
    }
    refresh();
  }

  /// Ask a connection for a recommendation (real notification;
  /// they answer with a skill endorsement / message).
  void askRecommendation(TMember m, String message) {
    if (m.uid == null) return;
    _notify(
      m.uid!,
      message.trim().isEmpty
          ? '$name asked you for a recommendation'
          : '$name asked for a recommendation: ${message.trim()}',
      route: '/talent_profile',
      type: 'recommendation_request',
    );
    refresh();
  }

  void deleteNotification(String notificationId) {
    final uid = _uid;
    if (uid == null) return;
    _write(_notifications.deleteOne(uid, notificationId));
    refresh();
  }

  void markNotificationRead(String notificationId) {
    final uid = _uid;
    if (uid == null) return;
    unawaited(
      _notifications
          .markRead(uid, notificationId)
          .then((_) {}, onError: (_) {}),
    );
  }

  void toggleLike(TPost p) {
    if (!canInteract) {
      lastWriteError = verificationBanner;
      notifyListeners();
      return;
    }
    p.liked = !p.liked;
    p.likes += p.liked ? 1 : -1;
    if (_uid != null) {
      p.liked ? p.likedBy.add(_uid!) : p.likedBy.remove(_uid);
    }
    if (p.docId != null && _uid != null)
      _write(
        _posts.setLiked(p.docId!, _uid!, p.liked),
        rollback: () {
          p.liked = !p.liked;
          p.likes += p.liked ? 1 : -1;
        },
      );
    refresh();
  }

  void togglePostSave(TPost p) {
    p.saved = !p.saved;
    if (p.docId != null && _uid != null)
      _write(
        _saved.setSaved(_uid!, 'post', p.docId!, p.saved),
        rollback: () => p.saved = !p.saved,
      );
    refresh();
  }

  void deletePost(TPost p) {
    posts.remove(p);
    if (p.docId != null) _write(_posts.deletePost(p.docId!));
    refresh();
  }

  void comment(TPost p, String comment) {
    if (!canInteract) {
      lastWriteError = verificationBanner;
      notifyListeners();
      return;
    }
    final text = comment.trim();
    if (text.isEmpty || text.length > Limits.comment) return;
    p.comments.add('$name: $text');
    p.commentDetails.add(
      TComment(
        author: name,
        text: text,
        authorId: _uid,
        authorPhoto: photoUrl.isEmpty ? null : photoUrl,
      ),
    );
    if (p.ownerId != null && p.ownerId != _uid) {
      _notify(
        p.ownerId!,
        '$name commented on your post',
        route: '/explore_feed',
        type: 'post_comment',
      );
    }
    _notifyMentions(text);
    if (p.docId != null) {
      _write(
        _posts.addComment(
          p.docId!,
          name,
          text,
          authorId: _uid,
          authorPhoto: photoUrl.isEmpty ? null : photoUrl,
        ),
      );
    }
    refresh();
  }

  /// Store-level gig actions operate on the public listing. The full
  /// create/edit form (My Gigs) goes through GigsViewModel instead,
  /// which also writes users/{uid}/gigs.
  void createGig(String title, String category, int price, String description) {
    gigs.insert(
      0,
      TGig(nextId(), title, category, price, description, name, ownerId: _uid),
    );
    refresh();
  }

  void editGig(
    TGig g,
    String title,
    String category,
    int price,
    String description,
  ) {
    g.title = title;
    g.category = category;
    g.price = price;
    g.description = description;
    refresh();
  }

  void deleteGig(TGig g) {
    gigs.remove(g);
    if (g.docId != null && g.ownerId == _uid)
      _write(gigRepository.deleteGig(g.docId!));
    refresh();
  }

  void toggleGigSave(TGig g) {
    g.saved = !g.saved;
    g.savesCount += g.saved ? 1 : -1;
    if (g.docId != null && _uid != null) {
      _write(
        _saved.setSaved(_uid!, 'gig', g.docId!, g.saved),
        rollback: () {
          g.saved = !g.saved;
          g.savesCount += g.saved ? 1 : -1;
        },
      );
      if (g.ownerId != _uid) _write(_product.recordGigSave(g.docId!, g.saved));
    }
    refresh();
  }

  void createProject(
    String title,
    String category,
    int budget,
    String description,
  ) {
    final local = TProject(
      nextId(),
      title,
      category,
      budget,
      description,
      name,
      ownerId: _uid,
    );
    projects.insert(0, local);
    final uid = _uid;
    if (uid != null) {
      _write(
        _projects
            .createProject(
              ownerId: uid,
              ownerName: name,
              title: title,
              category: category,
              budget: budget,
              description: description,
            )
            .then((id) {
              local.docId = id;
            }),
      );
      alertMatchingMembers(
        title: title,
        description: description,
        category: category,
        kind: 'project',
      );
      _notifyFollowers(
        '$companyDisplayNameValue posted a new opportunity: $title',
        route: '/company_page',
      );
    }
    refresh();
  }

  void editProject(
    TProject p,
    String title,
    String category,
    int budget,
    String description,
  ) {
    p.title = title;
    p.category = category;
    p.budget = budget;
    p.description = description;
    if (p.docId != null) {
      _write(
        _projects.updateProject(
          p.docId!,
          title: title,
          category: category,
          budget: budget,
          description: description,
        ),
      );
    }
    refresh();
  }

  void setProjectStatus(TProject p, String status) {
    p.status = status;
    if (p.docId != null) _write(_projects.setStatus(p.docId!, status));
    refresh();
  }

  void deleteProject(TProject p) {
    projects.remove(p);
    if (p.docId != null) _write(_projects.deleteProject(p.docId!));
    refresh();
  }

  Future<bool> apply(TProject p, String message) async {
    if (!canInteract) {
      lastWriteError = verificationBanner;
      notifyListeners();
      return false;
    }
    if (p.ownerId != null && p.ownerId == _uid) {
      lastWriteError = 'You cannot apply to your own project.';
      notifyListeners();
      return false;
    }
    if (hasAppliedToProject(p)) {
      lastWriteError = 'You already applied to this project.';
      notifyListeners();
      return false;
    }
    final local = TApplication(
      p.id,
      0,
      message,
      targetType: 'project',
      targetTitle: p.title,
      applicantId: _uid,
      ownerId: p.ownerId,
      applicantName: name,
      amount: p.budget,
      cv: myCvSnapshot(),
    );
    applications.add(local);
    final uid = _uid;
    refresh();
    if (uid != null && p.docId != null) {
      try {
        local.docId = await ApplyToTarget(applicationRepository)(
          Application(
            targetType: 'project',
            targetId: p.docId!,
            targetTitle: p.title,
            applicantId: uid,
            applicantName: name,
            ownerId: p.ownerId ?? '',
            message: message,
            amount: p.budget,
            cv: myCvSnapshot(),
          ),
        );
      } catch (e) {
        applications.remove(local);
        lastWriteError = 'Application could not be submitted: $e';
        refresh();
        return false;
      }
      _notify(uid, 'Application submitted for ${p.title}');
      if (p.ownerId != null && p.ownerId != uid) {
        _notify(
          p.ownerId!,
          '$name applied to ${p.title}',
          route: '/applications_received',
        );
      }
    }
    refresh();
    return true;
  }

  Future<bool> applyToGig(
    TGig gig,
    String proposal, {
    GigPackage? package,
  }) async {
    if (!canInteract) {
      lastWriteError = verificationBanner;
      notifyListeners();
      return false;
    }
    if (gig.ownerId != null && gig.ownerId == _uid) {
      lastWriteError = 'You cannot apply to your own gig.';
      notifyListeners();
      return false;
    }
    if (hasAppliedToGig(gig)) {
      lastWriteError = 'You already applied to this gig.';
      notifyListeners();
      return false;
    }
    gigApplications[gig.id] = proposal;
    final uid = _uid;
    refresh();
    if (uid != null && gig.docId != null) {
      try {
        await ApplyToTarget(applicationRepository)(
          Application(
            targetType: 'gig',
            targetId: gig.docId!,
            targetTitle: gig.title,
            applicantId: uid,
            applicantName: name,
            ownerId: gig.ownerId ?? '',
            message: proposal,
            amount: package?.price ?? gig.price,
            packageName: package?.name ?? '',
            packagePrice: package?.price ?? 0,
            cv: myCvSnapshot(),
          ),
        );
      } catch (e) {
        gigApplications.remove(gig.id);
        lastWriteError = 'Application could not be submitted: $e';
        refresh();
        return false;
      }
      gig.applicationsCount += 1;
      _write(_product.recordGigApplication(gig.docId!));
      _notify(uid, 'Applied to gig: ${gig.title}');
      if (gig.ownerId != null && gig.ownerId != uid) {
        _notify(
          gig.ownerId!,
          '$name applied to your gig ${gig.title}',
          route: '/applications_received',
        );
      }
    }
    refresh();
    return true;
  }

  /// Gated status change. Returns false (and changes nothing) for an
  /// invalid transition or a rejected write — never fake success.
  /// Owner decides Shortlisted/Accepted/Completed/Rejected; the
  /// applicant may only Withdraw their own Pending/Shortlisted one.
  Future<bool> updateApplication(TApplication a, String status) async {
    if (!canTransitionApplicationStatus(
      a.status,
      status,
      paymentStatus: a.paymentStatus,
    )) {
      lastWriteError = status == 'Completed'
          ? 'Completed needs funded escrow first.'
          : 'Application cannot move from ${a.status} to $status.';
      notifyListeners();
      return false;
    }
    final isWithdraw = status == 'Withdrawn';
    if (isWithdraw ? a.applicantId != _uid : a.ownerId != _uid) {
      // Local-only rows (no docId, tests) still update below.
      if (a.docId != null) {
        lastWriteError = isWithdraw
            ? 'Only the applicant can withdraw this application.'
            : 'Only the owner can change this application status.';
        notifyListeners();
        return false;
      }
    }
    final previous = a.status;
    a.status = status;
    refresh();
    if (a.docId != null) {
      try {
        await UpdateApplicationStatus(applicationRepository)(a.docId!, status);
      } catch (e) {
        a.status = previous;
        lastWriteError = 'Status could not be saved: $e';
        refresh();
        return false;
      }
      final other = isWithdraw ? a.ownerId : a.applicantId;
      if (other != null && other != _uid) {
        _notify(
          other,
          isWithdraw
              ? '$name withdrew the application for ${a.targetTitle}'
              : 'Your application for ${a.targetTitle} is $status',
          route: isWithdraw ? '/applications_received' : '/my_applications',
        );
      }
    }
    refresh();
    return true;
  }

  /// Verification tick flow: user requests (submits ID details note),
  /// admin approves in User management, tick appears everywhere.
  /// Rules stop users setting their own verified flag. The card
  /// itself is a private Storage object; only its path is stored
  /// ([cardPath]), never a public URL.
  Future<void> requestVerification(
    String idNote, {
    String? cardPath,
    String? institute,
    String? degreeValue,
    int? semesterValue,
    String? roll,
  }) async {
    final uid = _uid ?? StudentCardStorage.currentUid();
    if (uid == null) {
      throw StateError('Please sign in again to request verification.');
    }
    _uid ??= uid;
    // Unique institute+roll: the claim document is created in the
    // same batch as this profile write. A claim held by another
    // account blocks the submit with a clear message; a legacy
    // account without a claim gets one here. Changing institute or
    // roll frees the old claim in the same batch.
    final effectiveInstitute = (institute ?? university).trim();
    final effectiveRoll = (roll ?? rollNumber).trim();
    final isCardRoute =
        cardPath != null ||
        myVerificationMethod == StudentVerification.methodCard;
    final claimId = isCardRoute
        ? RollClaim.claimId(effectiveInstitute, effectiveRoll)
        : null;
    final db = FirebaseFirestore.instance;
    bool? claimHeld;
    if (claimId != null) {
      claimHeld = await RollClaims.heldByMe(db, claimId, uid);
    }
    final fields = <String, dynamic>{
      'verificationStatus': 'pending',
      'verificationNote': idNote.trim(),
      'verificationRequestedAt': FieldValue.serverTimestamp(),
      if (cardPath != null) ...{
        'verificationMethod': StudentVerification.methodCard,
        'studentCardPath': cardPath,
        // Replacing a legacy public card removes the public link
        // from the profile document at the same time.
        'studentCardUrl': FieldValue.delete(),
      },
      if (institute != null) 'university': institute,
      if (degreeValue != null) 'degree': degreeValue,
      if (semesterValue != null) 'semester': semesterValue,
      if (roll != null) 'rollNumber': roll,
      if (claimId != null) 'rollClaimId': claimId,
    };
    if (claimId == null || claimHeld == null) {
      // No pair to claim, or claims rules not published yet.
      await _users.updateProfile(uid, fields);
    } else {
      final batch = db.batch();
      batch.set(db.collection('users').doc(uid), {
        ...fields,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (claimHeld == false) {
        batch.set(
          RollClaims.ref(db, claimId),
          RollClaims.claimDoc(uid, effectiveInstitute, effectiveRoll),
        );
      }
      if (rollClaimId.isNotEmpty && rollClaimId != claimId) {
        batch.delete(RollClaims.ref(db, rollClaimId));
      }
      try {
        await batch.commit();
      } on FirebaseException catch (e) {
        // Lost a race for the same pair between the check above
        // and the batch: say so plainly instead of a raw error.
        if (e.code == 'permission-denied') {
          try {
            await RollClaims.heldByMe(db, claimId, uid);
          } on RollClaimTakenException {
            throw const RollClaimTakenException();
          } catch (_) {}
        }
        rethrow;
      }
    }
    myVerificationStatus = 'pending';
    if (cardPath != null) {
      myVerificationMethod = StudentVerification.methodCard;
      studentCardPath = cardPath;
      studentCardUrl = '';
    }
    if (institute != null) university = institute;
    if (degreeValue != null) degree = degreeValue;
    if (semesterValue != null) semester = semesterValue;
    if (roll != null) rollNumber = roll;
    if (claimId != null) rollClaimId = claimId;
    notifyListeners();
  }

  /// Uploads the student card to private Storage, then marks the
  /// account pending for admin review. The account must already
  /// exist (sign-up creates it first). If the profile update fails
  /// after the upload, the new object is deleted so no orphan card
  /// is left behind; replacing a card deletes the old object once
  /// the new path is saved.
  Future<void> submitStudentCardVerification({
    required Uint8List cardBytes,
    required String cardFilename,
    String? institute,
    String? degreeValue,
    int? semesterValue,
    String? roll,
  }) async {
    final uid = _uid ?? StudentCardStorage.currentUid();
    if (uid == null) {
      throw StateError('Please sign in again to upload your student card.');
    }
    _uid ??= uid;
    // Duplicate institute+roll is refused BEFORE the card upload,
    // so a blocked submit never leaves an orphan card behind.
    final claimId = RollClaim.claimId(
      (institute ?? university).trim(),
      (roll ?? rollNumber).trim(),
    );
    if (claimId != null) {
      await RollClaims.heldByMe(FirebaseFirestore.instance, claimId, uid);
    }
    final oldPath = studentCardPath;
    final path = await _studentCards.upload(uid, cardBytes, cardFilename);
    try {
      await requestVerification(
        'Student card',
        cardPath: path,
        institute: institute,
        degreeValue: degreeValue,
        semesterValue: semesterValue,
        roll: roll,
      );
    } catch (_) {
      // Roll back the orphan upload — unless it overwrote the card
      // the profile still points at (same canonical path), which
      // must stay for the pending review.
      if (path != oldPath) {
        try {
          await _studentCards.delete(path);
        } catch (_) {}
      }
      rethrow;
    }
    if (oldPath.isNotEmpty && oldPath != path) {
      try {
        await _studentCards.delete(oldPath);
      } catch (_) {
        lastWriteError = 'Your old student card could not be removed.';
        notifyListeners();
      }
    }
  }

  /// Withdraws a pending/rejected card request: the profile stops
  /// pointing at the card and the private object is deleted, so
  /// the identity image does not outlive the request. The account
  /// stays browse-only until a card is approved.
  Future<void> withdrawVerification() async {
    final uid = _uid ?? StudentCardStorage.currentUid();
    if (uid == null) {
      throw StateError('Please sign in again.');
    }
    await _users.updateProfile(uid, {
      'verificationStatus': 'none',
      'studentCardPath': FieldValue.delete(),
      'studentCardUrl': FieldValue.delete(),
    });
    myVerificationStatus = 'none';
    studentCardPath = '';
    studentCardUrl = '';
    notifyListeners();
    await _studentCards.deleteAllFor(uid);
  }

  /// Admin decision on one student-card request, in ONE profile
  /// write: status + tick + the rejection reason the student sees
  /// (cleared on approval). A failed write reverts the local member
  /// and rethrows, so the admin UI never claims a decision the
  /// server rejected. Rejecting requires a reason selected from
  /// [VerificationRejection.reasons] (composed by the caller).
  Future<void> adminSetVerified(
    TMember m,
    bool verified, {
    String rejectionReason = '',
  }) async {
    if (m.uid == null) return;
    if (!verified && rejectionReason.trim().isEmpty) {
      throw StateError('Select a rejection reason.');
    }
    final wasVerified = m.verified;
    final wasStatus = m.verificationStatus;
    m.verified = verified;
    m.verificationStatus = verified ? 'verified' : 'rejected';
    notifyListeners();
    try {
      await _users.updateProfile(m.uid!, {
        'verified': verified,
        'verificationStatus': m.verificationStatus,
        'verificationRejectionReason': verified ? '' : rejectionReason.trim(),
        'verificationReviewedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      m.verified = wasVerified;
      m.verificationStatus = wasStatus;
      notifyListeners();
      rethrow;
    }
    _notify(
      m.uid!,
      verified
          ? 'Your student verification is approved. Your account is active.'
          : 'Your student verification was not approved. Open your profile to see the reason.',
      route: '/my_profile',
    );
  }

  /// Bulk approve from the admin queue: every selected pending
  /// request is approved in one batch, then each student is
  /// notified. Returns how many were approved; on failure nothing
  /// changes locally and the error propagates.
  Future<int> adminApproveVerifications(List<TMember> selected) async {
    final targets = selected
        .where(
          (m) =>
              m.uid != null && !m.verified && m.verificationStatus == 'pending',
        )
        .toList();
    if (targets.isEmpty) return 0;
    final db = FirebaseFirestore.instance;
    final batch = db.batch();
    for (final m in targets) {
      batch.set(db.collection('users').doc(m.uid), {
        'verified': true,
        'verificationStatus': 'verified',
        'verificationRejectionReason': '',
        'verificationReviewedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    await batch.commit();
    for (final m in targets) {
      m.verified = true;
      m.verificationStatus = 'verified';
      _notify(
        m.uid!,
        'Your student verification is approved. Your account is active.',
        route: '/my_profile',
      );
    }
    notifyListeners();
    return targets.length;
  }

  Future<void> joinPremiumWaitlist() async {
    if (_uid == null) return;
    premiumWaitlist = true;
    notifyListeners();
    await _users.updateProfile(_uid!, {'premiumWaitlist': true});
  }

  /// Deletes a connection doc only when it exists: deleting a
  /// missing doc is denied by rules (resource is null), which
  /// surfaced as a permission-denied banner on Network.
  Future<void> _deleteConnectionDoc(String uid, String otherUid) async {
    final ref = FirebaseFirestore.instance
        .collection('connections')
        .doc(connectionPairId(uid, otherUid));
    final snap = await ref.get();
    if (snap.exists) await ref.delete();
  }

  /// Creates a pending invitation only when no doc exists yet.
  /// A stale local state (invitation already sent from another
  /// session) used to re-set the existing doc, which rules deny
  /// as an update. Returns true when a new invitation was sent.
  Future<bool> _createConnectionDoc(String uid, TMember m) async {
    final ref = FirebaseFirestore.instance
        .collection('connections')
        .doc(connectionPairId(uid, m.uid!));
    final snap = await ref.get();
    if (snap.exists) {
      final data = snap.data() ?? const <String, dynamic>{};
      final status = data['status'] as String? ?? '';
      if (status == 'accepted') {
        m.connected = true;
        m.connectionState = 'connected';
      } else if (status == 'pending') {
        m.connected = false;
        m.connectionState = data['fromId'] == uid
            ? 'pending_sent'
            : 'pending_received';
      }
      notifyListeners();
      return false;
    }
    await ref.set({
      'participants': [uid, m.uid],
      'fromId': uid,
      'toId': m.uid,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return true;
  }

  /// Real invitation flow over connections/{pairId}:
  /// Connect sends a pending invitation, Pending withdraws it,
  /// Accept (pending_received) accepts, Connected removes.
  /// Legacy one-way relation flags are cleared on remove.
  void toggleConnection(TMember m) {
    if (!canInteract) {
      lastWriteError = verificationBanner;
      notifyListeners();
      return;
    }
    final uid = _uid;
    if (uid == null || m.uid == null || m.uid == uid) {
      // Signed-out/local fallback keeps the old optimistic flag.
      m.connected = !m.connected;
      m.connectionState = m.connected ? 'connected' : 'none';
      refresh();
      return;
    }
    final previousState = m.connectionState;
    final previousConnected = m.connected;
    void rollback() {
      m.connectionState = previousState;
      m.connected = previousConnected;
    }

    final ref = FirebaseFirestore.instance
        .collection('connections')
        .doc(connectionPairId(uid, m.uid!));
    switch (m.connectionState) {
      case 'connected':
        m.connected = false;
        m.connectionState = 'none';
        _connectionDocs.remove(m.uid);
        _write(_deleteConnectionDoc(uid, m.uid!), rollback: rollback);
        _write(
          _saved.setRelation(uid, m.uid!, 'connected', false),
          silent: true,
        );
      case 'pending_sent':
        m.connectionState = 'none';
        _connectionDocs.remove(m.uid);
        _write(_deleteConnectionDoc(uid, m.uid!), rollback: rollback);
      case 'pending_received':
        m.connected = true;
        m.connectionState = 'connected';
        _write(
          ref.update({
            'status': 'accepted',
            'updatedAt': FieldValue.serverTimestamp(),
          }),
          rollback: rollback,
        );
        _notify(
          m.uid!,
          '$name accepted your connection invitation',
          route: '/people_discovery',
          type: 'connection_accepted',
        );
      default:
        m.connectionState = 'pending_sent';
        _write(
          _createConnectionDoc(uid, m).then((sent) {
            if (sent) {
              _notify(
                m.uid!,
                '$name sent you a connection invitation',
                route: '/people_discovery',
                type: 'connection_invitation',
              );
            }
          }),
          rollback: rollback,
        );
    }
    refresh();
  }

  void toggleShortlist(TMember m) {
    if (!canInteract) {
      lastWriteError = verificationBanner;
      notifyListeners();
      return;
    }
    m.shortlisted = !m.shortlisted;
    if (m.uid != null && _uid != null)
      _write(_saved.setRelation(_uid!, m.uid!, 'shortlisted', m.shortlisted));
    refresh();
  }

  void toggleBlocked(TMember m) {
    m.blocked = !m.blocked;
    final uid = _uid;
    if (m.uid != null) {
      m.blocked ? blockedUsers.add(m.uid!) : blockedUsers.remove(m.uid);
    }
    if (m.uid != null && uid != null) {
      // Writes blockedUsers + relation flag + thread blockedBy, so
      // the blocked person genuinely cannot message me again.
      _write(
        SetBlocked(messageRepository)(
          myUid: uid,
          otherUid: m.uid!,
          blocked: m.blocked,
        ),
      );
    }
    refresh();
  }

  void toggleProjectSave(TProject p) {
    final saved = !savedProjects.contains(p.id);
    saved ? savedProjects.add(p.id) : savedProjects.remove(p.id);
    if (p.docId != null && _uid != null)
      _write(
        _saved.setSaved(_uid!, 'project', p.docId!, saved),
        rollback: () {
          saved ? savedProjects.remove(p.id) : savedProjects.add(p.id);
        },
      );
    refresh();
  }

  void openChat(TChatThread thread) {
    activeChatId = thread.docId;
    activeChatOtherUid = thread.otherUid;
    activeChatTitle = thread.otherName;
    chats.clear();
    unawaited(_chatSub?.cancel() ?? Future.value());
    // Signature of the incoming messages already marked read, so
    // the receipt write fires once per new batch, not per rebuild.
    var markedSignature = '';
    _chatSub = WatchMessages(messageRepository)(thread.docId).listen((list) {
      // A cancelled subscription can still deliver once; never let
      // a previous thread overwrite the active conversation.
      if (activeChatId != thread.docId) return;
      chats
        ..clear()
        ..addAll(
          list.map(
            (m) => TChat(
              m.text,
              m.senderId == _uid,
              timeLabel(m.createdAt),
              docId: m.id,
              senderId: m.senderId,
              seenByOther: _uid != null && m.seenByOther(_uid!),
              deleted: m.deleted,
              attachmentUrl: m.attachmentUrl,
              attachmentName: m.attachmentName,
              attachmentType: m.attachmentType,
              attachmentSize: m.attachmentSize,
            ),
          ),
        );
      notifyListeners();
      // Read receipts: opening (or staying in) the thread marks
      // incoming messages seen and zeroes my unread count.
      final uid = _uid;
      if (uid != null && activeChatId == thread.docId) {
        final unreadIds = list
            .where((m) => m.senderId != uid && !m.isReadBy(uid))
            .map((m) => m.id)
            .join(',');
        if (unreadIds.isNotEmpty && unreadIds != markedSignature) {
          markedSignature = unreadIds;
          unawaited(
            MarkThreadRead(messageRepository)(
              chatId: thread.docId,
              uid: uid,
            ).catchError((Object _) {}),
          );
        }
      }
    }, onError: (_) {});
    notifyListeners();
  }

  /// True only when the chat with [member] actually opened.
  /// Callers must not navigate or send on false — the previously
  /// active thread may belong to someone else.
  Future<bool> startChatWith(TMember member) async {
    final uid = _uid;
    if (uid == null || member.uid == null) {
      lastWriteError = 'Please sign in again.';
      notifyListeners();
      return false;
    }
    if (!canInteract) {
      lastWriteError = verificationBanner;
      notifyListeners();
      return false;
    }
    if (member.blocked || blockedUsers.contains(member.uid)) {
      lastWriteError = 'Messaging is blocked between you and this person.';
      notifyListeners();
      return false;
    }
    try {
      final chatId = await StartChat(messageRepository)(
        myUid: uid,
        myName: name,
        otherUid: member.uid!,
        otherName: member.name,
      );
      openChat(TChatThread(chatId, member.name, '', otherUid: member.uid));
      return true;
    } catch (e) {
      lastWriteError = SmartHelper.friendlyError(e);
      notifyListeners();
      return false;
    }
  }

  DateTime? _lastTypingSent;

  /// Typing presence for the active thread, throttled so a burst
  /// of keystrokes writes at most once every 3 seconds. Clearing
  /// always goes through immediately.
  void setTyping(bool typing) {
    final chatId = activeChatId;
    final uid = _uid;
    if (chatId == null || uid == null) return;
    final now = DateTime.now();
    if (typing &&
        _lastTypingSent != null &&
        now.difference(_lastTypingSent!) < const Duration(seconds: 3)) {
      return;
    }
    _lastTypingSent = typing ? now : null;
    unawaited(
      SetTyping(messageRepository)(
        chatId: chatId,
        uid: uid,
        typing: typing,
      ).catchError((Object _) {}),
    );
  }

  /// Validates, rate-limits and block-checks before sending.
  /// Returns a friendly error for the UI, or null when accepted.
  String? sendMessage(String value) {
    if (!canInteract) return verificationBanner;
    final check = SmartHelper.validateMessage(value);
    if (!check.isValid) return check.error;
    final other = activeChatOtherUid;
    if (activeChatBlocked || (other != null && blockedUsers.contains(other))) {
      return 'Messaging is blocked between you and this person.';
    }
    final chatId = activeChatId;
    if (chatId != null && _uid != null) {
      final limitError = _messageRateLimiter.tryAcquire();
      if (limitError != null) return limitError;
    }
    final optimistic = TChat(check.cleaned, true, 'Now', senderId: _uid);
    chats.add(optimistic);
    if (chatId != null && _uid != null) {
      final uid = _uid!;
      unawaited(
        SendMessage(messageRepository)(
              chatId: chatId,
              senderId: uid,
              text: check.cleaned,
            )
            .then((_) {
              // Notify only after the message really landed.
              if (other != null && other != uid) {
                _notify(other, '$name sent you a message', route: '/messages');
              }
            })
            .catchError((Object e) {
              chats.remove(optimistic);
              lastWriteError = SmartHelper.friendlyError(e);
              notifyListeners();
            }),
      );
    }
    refresh();
    return null;
  }

  /// Sends a PDF/photo attachment (already uploaded to Cloudinary)
  /// with an optional caption. Returns an error or null.
  String? sendAttachmentMessage({
    required String url,
    required String fileName,
    required String type, // pdf | image
    required int size,
    String caption = '',
  }) {
    if (!canInteract) return verificationBanner;
    final chatId = activeChatId;
    final uid = _uid;
    if (chatId == null || uid == null) {
      return 'Open a conversation first.';
    }
    if (activeChatBlocked) {
      return 'Messaging is blocked between you and this person.';
    }
    final limitError = _messageRateLimiter.tryAcquire();
    if (limitError != null) return limitError;
    final optimistic = TChat(
      caption.trim(),
      true,
      'Now',
      senderId: uid,
      attachmentUrl: url,
      attachmentName: fileName,
      attachmentType: type,
      attachmentSize: size,
    );
    chats.add(optimistic);
    final other = activeChatOtherUid;
    unawaited(
      SendMessage(messageRepository)(
            chatId: chatId,
            senderId: uid,
            text: caption.trim(),
            attachmentUrl: url,
            attachmentName: fileName,
            attachmentType: type,
            attachmentSize: size,
          )
          .then((_) {
            if (other != null && other != uid) {
              _notify(
                other,
                '$name sent you an attachment',
                route: '/messages',
              );
            }
          })
          .catchError((Object e) {
            chats.remove(optimistic);
            lastWriteError = SmartHelper.friendlyError(e);
            notifyListeners();
          }),
    );
    refresh();
    return null;
  }

  Future<String> uploadChatAttachment(Uint8List bytes, String filename) {
    final uid = _uid;
    if (uid == null) throw const MediaException('Please sign in again.');
    return mediaRepository.uploadAttachment(
      uid: uid,
      bytes: bytes,
      filename: filename,
    );
  }

  /// Soft-deletes one of my own messages in the active thread.
  void deleteChatMessage(TChat message) {
    final chatId = activeChatId;
    final uid = _uid;
    if (chatId == null || uid == null || message.docId == null) return;
    if (!message.mine || message.deleted) return;
    final oldText = message.text;
    // TChat text is final in the entity; swap the row optimistically.
    final index = chats.indexOf(message);
    final replacement = TChat(
      'Message deleted',
      true,
      message.time,
      docId: message.docId,
      senderId: message.senderId,
      seenByOther: message.seenByOther,
      deleted: true,
    );
    if (index >= 0) chats[index] = replacement;
    _write(
      DeleteMessage(messageRepository)(
        chatId: chatId,
        messageId: message.docId!,
        senderId: uid,
      ),
      rollback: () {
        final i = chats.indexOf(replacement);
        if (i >= 0) {
          chats[i] = TChat(
            oldText,
            true,
            message.time,
            docId: message.docId,
            senderId: message.senderId,
            seenByOther: message.seenByOther,
          );
        }
      },
    );
    refresh();
  }

  /// Block/unblock the person in the active conversation.
  void setActiveChatBlocked(bool blocked) {
    final uid = _uid;
    final other = activeChatOtherUid;
    if (uid == null || other == null) return;
    blocked ? blockedUsers.add(other) : blockedUsers.remove(other);
    for (final m in members) {
      if (m.uid == other) m.blocked = blocked;
    }
    for (final t in chatThreads) {
      if (t.docId == activeChatId) {
        t.blockedByMe = blocked;
        t.blocked = blocked || t.blocked;
        if (!blocked) t.blocked = false;
      }
    }
    _write(
      SetBlocked(messageRepository)(
        myUid: uid,
        otherUid: other,
        blocked: blocked,
        chatId: activeChatId,
      ),
    );
    refresh();
  }

  void addPortfolio(
    String title, {
    String description = '',
    String imageUrl = '',
  }) {
    if (!portfolio.contains(title)) portfolio.add(title);
    portfolioDetails[title] = description;
    portfolioImages[title] = imageUrl;
    final uid = _uid;
    if (uid != null) {
      _write(
        _portfolioRepo.add(uid, title, description, imageUrl: imageUrl).then((
          id,
        ) {
          _portfolioDocIds[title] = id;
        }),
      );
    }
    refresh();
  }

  void removePortfolio(String title) {
    portfolio.remove(title);
    portfolioDetails.remove(title);
    portfolioImages.remove(title);
    final docId = _portfolioDocIds.remove(title);
    if (docId != null && _uid != null)
      _write(_portfolioRepo.remove(_uid!, docId));
    refresh();
  }

  void fileReport(
    String topic, {
    String targetType = '',
    String targetId = '',
  }) {
    final local = TReport(nextId(), topic, reporterId: _uid);
    reports.insert(0, local);
    final uid = _uid;
    if (uid != null) {
      _write(
        _reports
            .createReport(
              reporterId: uid,
              topic: topic,
              targetType: targetType,
              targetId: targetId,
            )
            .then((id) {
              local.docId = id;
            }),
      );
    }
    refresh();
  }

  void toggleReport(TReport report) {
    report.resolved = !report.resolved;
    if (report.docId != null)
      _write(_reports.setResolved(report.docId!, report.resolved));
    refresh();
  }

  void _notify(
    String uid,
    String title, {
    String route = '/notifications',
    String? type,
  }) {
    if (uid == _uid) alerts.insert(0, title);
    _write(
      _notifications.add(
        uid,
        title,
        route: route,
        actorId: _uid,
        actorName: name,
        actorPhoto: photoUrl.isEmpty ? null : photoUrl,
        type: type,
      ),
      silent: true,
    );
  }

  // ---------------- Product-level features ----------------

  static DateTime? _timestampToDate(Object? value) {
    if (value == null) return null;
    try {
      return (value as dynamic).toDate() as DateTime;
    } catch (_) {
      return null;
    }
  }

  static bool _premiumFromDoc(Map<String, dynamic> d) {
    final until = _timestampToDate(d['premiumUntil']);
    return until != null && until.isAfter(DateTime.now());
  }

  TEndorsement _toEndorsement(Map<String, dynamic> d) => TEndorsement(
    docId: d['_id'] as String?,
    studentId: d['studentId'] as String? ?? '',
    studentName: d['studentName'] as String? ?? '',
    skill: d['skill'] as String? ?? '',
    endorserId: d['endorserId'] as String? ?? '',
    endorserName: d['endorserName'] as String? ?? '',
    status: d['status'] as String? ?? 'pending',
    note: d['note'] as String? ?? '',
  );

  TPremiumSubscription _toPremium(Map<String, dynamic> d) =>
      TPremiumSubscription(
        docId: d['_id'] as String?,
        userId: d['userId'] as String? ?? '',
        planId: d['planId'] as String? ?? '',
        amount: (d['amount'] as num?)?.toInt() ?? 0,
        status: d['status'] as String? ?? 'pending_payment',
        paymentMethod: d['paymentMethod'] as String?,
        tid: d['tid'] as String?,
        screenshotUrl: d['screenshotUrl'] as String?,
        rejectionNote: d['rejectionNote'] as String?,
        activatedAt: _timestampToDate(d['activatedAt']),
        expiresAt: _timestampToDate(d['expiresAt']),
      );

  void _applySellerLevels() {
    for (final m in members) {
      if (m.uid == null) continue;
      m.completedOrders = completedOrdersFor(
        applications.map((a) => (applicantId: a.applicantId, status: a.status)),
        m.uid!,
      );
    }
  }

  void _watchAdminProduct() {
    if (_adminProductWatching) return;
    _adminProductWatching = true;
    _listen(_product.watchPendingEndorsements(), (docs) {
      pendingEndorsements
        ..clear()
        ..addAll(docs.map(_toEndorsement));
      notifyListeners();
    });
    _listen(_product.watchPendingPremium(), (docs) {
      pendingPremium
        ..clear()
        ..addAll(docs.map(_toPremium));
      notifyListeners();
    });
  }

  /// Student requests a teacher endorsement for one skill.
  Future<void> requestEndorsement(TMember teacher, String skill) async {
    final uid = _uid;
    if (uid == null || teacher.uid == null) return;
    if (!canRequestEndorsement(
      requesterId: uid,
      endorserId: teacher.uid!,
      skill: skill,
    )) {
      throw const PaymentException(
        'Choose a teacher and enter a skill (2-60 characters). You cannot endorse yourself.',
      );
    }
    await _product.requestEndorsement(
      studentId: uid,
      studentName: name,
      skill: skill,
      endorserId: teacher.uid!,
      endorserName: teacher.name,
    );
    _notify(
      teacher.uid!,
      '$name requested your endorsement for ${skill.trim()}',
      route: '/endorsements',
    );
    refresh();
  }

  /// Teacher/admin approves or declines an endorsement request.
  Future<void> decideEndorsement(TEndorsement e, bool approve) async {
    final uid = _uid;
    if (uid == null || e.docId == null) return;
    if (!canDecideEndorsement(
      actorId: uid,
      studentId: e.studentId,
      endorserId: e.endorserId,
      actorIsAdmin: role == 'admin',
      status: e.status,
    )) {
      throw const PaymentException(
        'Only the requested teacher or an admin can decide this endorsement.',
      );
    }
    await _product.decideEndorsement(
      e.docId!,
      status: approve ? 'approved' : 'declined',
      studentId: e.studentId,
      decidedBy: uid,
    );
    e.status = approve ? 'approved' : 'declined';
    pendingEndorsements.removeWhere((x) => x.docId == e.docId);
    if (e.studentId != uid) {
      _notify(
        e.studentId,
        approve
            ? '${e.endorserName} endorsed your ${e.skill} skill'
            : 'Your ${e.skill} endorsement request was declined',
        route: '/endorsements',
      );
    }
    refresh();
  }

  void toggleFollow(TMember m) {
    final uid = _uid;
    if (uid == null || m.uid == null || m.uid == uid) return;
    // Pending card students browse only; unfollowing stays allowed
    // so a pre-existing follow can always be undone.
    if (!canInteract && !m.followingByMe) {
      lastWriteError = verificationBanner;
      notifyListeners();
      return;
    }
    final next = !m.followingByMe;
    m.followingByMe = next;
    m.followers += next ? 1 : -1;
    myFollowing += next ? 1 : -1;
    if (next) {
      followingIds = {...followingIds, m.uid!};
      _notify(
        m.uid!,
        '$name started following you',
        route: '/people_discovery',
      );
    } else {
      followingIds = {...followingIds}..remove(m.uid);
      mutedAuthorIds = {...mutedAuthorIds}..remove(m.uid);
      m.mutedByMe = false;
    }
    _write(_product.setFollow(uid, m.uid!, next));
    refresh();
  }

  /// Mute/unmute a followed author's follower notifications
  /// (follows doc `muted`). Following itself is unchanged.
  void toggleMuteAuthor(TMember m) {
    final uid = _uid;
    if (uid == null || m.uid == null || m.uid == uid) return;
    if (!followingIds.contains(m.uid)) return;
    final next = !m.mutedByMe;
    m.mutedByMe = next;
    mutedAuthorIds = next
        ? {...mutedAuthorIds, m.uid!}
        : ({...mutedAuthorIds}..remove(m.uid));
    _write(_product.setMuted(uid, m.uid!, next));
    refresh();
  }

  /// Counts one profile view per viewer per day (never own profile).
  void recordProfileView(TMember m) {
    final uid = _uid;
    if (uid == null || m.uid == null || m.uid == uid) return;
    final key = '${m.uid}_${DateTime.now().toIso8601String().substring(0, 10)}';
    if (!_viewedProfilesToday.add(key)) return;
    m.profileViews += 1;
    _write(
      _product.recordProfileView(m.uid!),
      silent: true,
      rollback: () => m.profileViews -= 1,
    );
  }

  /// Counts one gig view per session (never the owner's own view).
  void recordGigView(TGig g) {
    final uid = _uid;
    if (uid == null || g.docId == null || g.ownerId == uid) return;
    if (!_viewedGigsSession.add(g.docId!)) return;
    g.views += 1;
    _write(
      _product.recordGigView(g.docId!),
      silent: true,
      rollback: () => g.views -= 1,
    );
  }

  GigAnalytics analyticsFor(TGig g) => GigAnalytics(
    views: g.views,
    applications: g.applicationsCount,
    saves: g.savesCount,
  );

  List<TGig> get myGigs =>
      gigs.where((g) => g.ownerId != null && g.ownerId == _uid).toList();

  /// Repost/share a post to your own feed with original attribution.
  void repost(TPost p) {
    final uid = _uid;
    if (uid == null) return;
    // Spam guard: one repost of the same post per user.
    if (p.docId != null &&
        posts.any((x) => isOwnPost(x) && x.repostOf == p.docId)) {
      return;
    }
    p.reposts += 1;
    final text = p.text;
    final local = TPost(
      nextId(),
      name,
      text,
      kind: p.kind,
      ownerId: uid,
      authorRole: role,
      createdAt: DateTime.now(),
      repostOf: p.docId,
      originalAuthor: p.author,
      mediaUrl: p.mediaUrl,
      mediaName: p.mediaName,
    );
    posts.insert(0, local);
    _write(
      _posts
          .createPost(
            authorId: uid,
            authorName: name,
            text: text,
            kind: p.kind,
            mediaName: p.mediaName,
            mediaUrl: p.mediaUrl,
            repostOf: p.docId,
            originalAuthor: p.author,
            authorRole: role,
          )
          .then((id) {
            local.docId = id;
          }),
    );
    if (p.docId != null) _write(_product.recordRepost(p.docId!));
    if (p.ownerId != null && p.ownerId != uid) {
      _notify(p.ownerId!, '$name reposted your post', route: '/explore_feed');
    }
    refresh();
  }

  /// Skill alerts: when a gig/project is created, members whose
  /// skills match get a real notification document. Runs on the
  /// creator's client with the members it can already see; a server
  /// trigger would replace this when Blaze is available.
  void alertMatchingMembers({
    required String title,
    required String description,
    required String category,
    required String kind,
  }) {
    final uid = _uid;
    // Client gigs also notify every follower of the client page
    // (projects/posts notify at their own publish sites).
    if (kind == 'gig') {
      _notifyFollowers(
        '$companyDisplayNameValue published a new gig: $title',
        route: '/company_page',
      );
    }
    for (final m in members) {
      if (m.uid == null || m.uid == uid) continue;
      if (matchesSkills(
        userSkills: m.skill,
        title: title,
        description: description,
        category: category,
      )) {
        _notify(
          m.uid!,
          'New $kind matching your skills: $title',
          route: kind == 'gig' ? '/discover_gigs' : '/my_projects',
        );
      }
    }
  }

  // ---- Order milestones ----
  StreamSubscription<dynamic>? _milestoneSub;
  void watchMilestonesFor(String applicationId) {
    if (milestonesApplicationId == applicationId) return;
    milestonesApplicationId = applicationId;
    milestones.clear();
    unawaited(_milestoneSub?.cancel() ?? Future.value());
    _milestoneSub = _product.watchMilestones(applicationId).listen((docs) {
      milestones
        ..clear()
        ..addAll(
          docs.map(
            (d) => TMilestone(
              docId: d['_id'] as String?,
              applicationId: applicationId,
              title: d['title'] as String? ?? '',
              status: d['status'] as String? ?? 'proposed',
              proposedBy: d['proposedBy'] as String? ?? '',
              proposedByName: d['proposedByName'] as String? ?? '',
            ),
          ),
        );
      notifyListeners();
    }, onError: (_) {});
  }

  Future<void> proposeMilestone(
    TApplication a,
    String title,
    String otherUid,
  ) async {
    final uid = _uid;
    if (uid == null || a.docId == null || title.trim().isEmpty) return;
    await _product.proposeMilestone(
      a.docId!,
      title: title,
      proposedBy: uid,
      proposedByName: name,
    );
    if (otherUid.isNotEmpty && otherUid != uid) {
      _notify(
        otherUid,
        '$name proposed a milestone: ${title.trim()}',
        route: '/messages',
      );
    }
    refresh();
  }

  Future<void> setMilestoneStatus(
    TApplication a,
    TMilestone m,
    String status,
  ) async {
    if (a.docId == null || m.docId == null) return;
    if (!canTransitionMilestone(m.status, status)) {
      throw PaymentException(
        'Milestone cannot move from ${m.status} to $status.',
      );
    }
    await _product.setMilestoneStatus(a.docId!, m.docId!, status);
    m.status = status;
    refresh();
  }

  void markAlertsRead() {
    alerts.clear();
    if (_uid != null) _write(_notifications.markAllRead(_uid!));
    refresh();
  }
}

/// Normalizes a Pakistani mobile number to 03XXXXXXXXX, or null when
/// it is not a plausible JazzCash/Easypaisa number.
String? normalizePkMobile(String raw) {
  var digits = raw.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.startsWith('+92')) digits = '0${digits.substring(3)}';
  if (digits.startsWith('92') && digits.length == 12) {
    digits = '0${digits.substring(2)}';
  }
  return RegExp(r'^03[0-9]{9}$').hasMatch(digits) ? digits : null;
}
