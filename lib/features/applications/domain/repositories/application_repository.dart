import '../entities/application.dart';

/// Repository interface (domain layer) for applications.
abstract class ApplicationRepository {
  Future<String> apply(Application application);
  Stream<List<Application>> watchMine(String uid);
  Stream<List<Application>> watchReceived(String uid);
  Future<void> updateStatus(String id, String status);
  Future<void> updatePaymentStatus(String id, String paymentStatus);

  /// Payer submits a manual JazzCash/Easypaisa payment:
  /// pending -> pending_verification (proof fields written).
  Future<void> submitManualPayment(
    String id, {
    required String paymentMethod,
    required String paymentNumber,
    required String tid,
    required String screenshotUrl,
    required String submittedBy,
  });

  /// Admin verifies a submitted manual payment:
  /// pending_verification -> funded.
  Future<void> verifyManualPayment(String id, {required String verifiedBy});

  /// Admin rejects a submitted manual payment:
  /// pending_verification -> pending, with a note for the payer.
  Future<void> rejectManualPayment(
    String id, {
    required String verifiedBy,
    required String rejectionNote,
  });

  /// Admin queue: every application awaiting payment verification.
  Stream<List<Application>> watchPendingVerification();
}
