import '../../domain/entities/application.dart';
import '../../domain/repositories/application_repository.dart';
import '../datasources/application_firestore_datasource.dart';

class ApplicationRepositoryImpl implements ApplicationRepository {
  ApplicationRepositoryImpl(this._datasource);
  final ApplicationFirestoreDatasource _datasource;

  @override
  Future<String> apply(Application application) => _datasource.apply(application);
  @override
  Stream<List<Application>> watchMine(String uid) => _datasource.watchMine(uid);
  @override
  Stream<List<Application>> watchReceived(String uid) => _datasource.watchReceived(uid);
  @override
  Future<void> updateStatus(String id, String status) => _datasource.updateStatus(id, status);
  @override
  Future<void> updatePaymentStatus(String id, String paymentStatus) =>
      _datasource.updatePaymentStatus(id, paymentStatus);
  @override
  Future<void> submitManualPayment(
    String id, {
    required String paymentMethod,
    required String paymentNumber,
    required String tid,
    required String screenshotUrl,
    required String submittedBy,
  }) =>
      _datasource.submitManualPayment(
        id,
        paymentMethod: paymentMethod,
        paymentNumber: paymentNumber,
        tid: tid,
        screenshotUrl: screenshotUrl,
        submittedBy: submittedBy,
      );
  @override
  Future<void> verifyManualPayment(String id, {required String verifiedBy}) =>
      _datasource.verifyManualPayment(id, verifiedBy: verifiedBy);
  @override
  Future<void> rejectManualPayment(
    String id, {
    required String verifiedBy,
    required String rejectionNote,
  }) =>
      _datasource.rejectManualPayment(id,
          verifiedBy: verifiedBy, rejectionNote: rejectionNote);
  @override
  Stream<List<Application>> watchPendingVerification() =>
      _datasource.watchPendingVerification();
}
