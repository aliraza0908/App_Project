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
}
