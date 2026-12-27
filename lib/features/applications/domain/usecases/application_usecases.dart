import '../entities/application.dart';
import '../repositories/application_repository.dart';

class ApplyToTarget {
  const ApplyToTarget(this._repository);
  final ApplicationRepository _repository;
  Future<String> call(Application application) =>
      _repository.apply(application);
}

class WatchMyApplications {
  const WatchMyApplications(this._repository);
  final ApplicationRepository _repository;
  Stream<List<Application>> call(String uid) => _repository.watchMine(uid);
}

class WatchReceivedApplications {
  const WatchReceivedApplications(this._repository);
  final ApplicationRepository _repository;
  Stream<List<Application>> call(String uid) => _repository.watchReceived(uid);
}

class UpdateApplicationStatus {
  const UpdateApplicationStatus(this._repository);
  final ApplicationRepository _repository;
  Future<void> call(String id, String status) =>
      _repository.updateStatus(id, status);
}
