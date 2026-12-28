import '../../domain/interview.dart';
import '../../domain/repositories/interview_repository.dart';
import '../datasources/interview_firestore_datasource.dart';

class InterviewRepositoryImpl implements InterviewRepository {
  InterviewRepositoryImpl(this._datasource);

  final InterviewFirestoreDatasource _datasource;

  @override
  Future<String> create(Interview interview) => _datasource.create(interview);

  @override
  Stream<List<Interview>> watchForCompany(String companyId) =>
      _datasource.watchForCompany(companyId);

  @override
  Stream<List<Interview>> watchForStudent(String studentId) =>
      _datasource.watchForStudent(studentId);

  @override
  Future<void> respondToInvite({
    required String interviewId,
    required String status,
  }) => _datasource.respondToInvite(
    interviewId: interviewId,
    status: status,
  );

  @override
  Future<void> requestNewTime({
    required String interviewId,
    required DateTime requestedAt,
  }) => _datasource.requestNewTime(
    interviewId: interviewId,
    requestedAt: requestedAt,
  );

  @override
  Future<void> respondToTimeRequest({
    required String interviewId,
    required bool approve,
  }) => _datasource.respondToTimeRequest(
    interviewId: interviewId,
    approve: approve,
  );

  @override
  Future<void> cancelInterview(String interviewId) =>
      _datasource.cancelInterview(interviewId);

  @override
  Future<bool> getReminderEnabled(String uid) =>
      _datasource.getReminderEnabled(uid);

  @override
  Future<void> setReminderEnabled(String uid, bool enabled) =>
      _datasource.setReminderEnabled(uid, enabled);
}
