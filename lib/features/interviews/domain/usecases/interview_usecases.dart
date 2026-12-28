import '../interview.dart';
import '../repositories/interview_repository.dart';

class CreateInterview {
  const CreateInterview(this._repository);
  final InterviewRepository _repository;

  Future<String> call(Interview interview) => _repository.create(interview);
}

class WatchCompanyInterviews {
  const WatchCompanyInterviews(this._repository);
  final InterviewRepository _repository;

  Stream<List<Interview>> call(String companyId) =>
      _repository.watchForCompany(companyId);
}

class WatchStudentInterviews {
  const WatchStudentInterviews(this._repository);
  final InterviewRepository _repository;

  Stream<List<Interview>> call(String studentId) =>
      _repository.watchForStudent(studentId);
}

class RespondToInterviewInvite {
  const RespondToInterviewInvite(this._repository);
  final InterviewRepository _repository;

  Future<void> call({
    required String interviewId,
    required String status,
  }) => _repository.respondToInvite(
    interviewId: interviewId,
    status: status,
  );
}

class RequestInterviewTime {
  const RequestInterviewTime(this._repository);
  final InterviewRepository _repository;

  Future<void> call({
    required String interviewId,
    required DateTime requestedAt,
  }) => _repository.requestNewTime(
    interviewId: interviewId,
    requestedAt: requestedAt,
  );
}

class RespondToInterviewTimeRequest {
  const RespondToInterviewTimeRequest(this._repository);
  final InterviewRepository _repository;

  Future<void> call({
    required String interviewId,
    required bool approve,
  }) => _repository.respondToTimeRequest(
    interviewId: interviewId,
    approve: approve,
  );
}

class CancelInterview {
  const CancelInterview(this._repository);
  final InterviewRepository _repository;

  Future<void> call(String interviewId) =>
      _repository.cancelInterview(interviewId);
}

class GetInterviewReminderSetting {
  const GetInterviewReminderSetting(this._repository);
  final InterviewRepository _repository;

  Future<bool> call(String uid) => _repository.getReminderEnabled(uid);
}

class SetInterviewReminderSetting {
  const SetInterviewReminderSetting(this._repository);
  final InterviewRepository _repository;

  Future<void> call(String uid, bool enabled) =>
      _repository.setReminderEnabled(uid, enabled);
}
