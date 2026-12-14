import '../entities/application.dart';

/// Repository interface (domain layer) for applications.
abstract class ApplicationRepository {
  Future<String> apply(Application application);
  Stream<List<Application>> watchMine(String uid);
  Stream<List<Application>> watchReceived(String uid);
  Future<void> updateStatus(String id, String status);
  Future<void> updatePaymentStatus(String id, String paymentStatus);
}
