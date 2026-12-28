import '../interview.dart';

abstract class InterviewRepository {
  Future<String> create(Interview interview);
  Stream<List<Interview>> watchForCompany(String companyId);
  Stream<List<Interview>> watchForStudent(String studentId);
  Future<void> respondToInvite({
    required String interviewId,
    required String status,
  });
  Future<void> requestNewTime({
    required String interviewId,
    required DateTime requestedAt,
  });
  Future<void> respondToTimeRequest({
    required String interviewId,
    required bool approve,
  });
  Future<void> cancelInterview(String interviewId);
  Future<bool> getReminderEnabled(String uid);
  Future<void> setReminderEnabled(String uid, bool enabled);
}
