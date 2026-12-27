import 'call.dart';

abstract class CallRepository {
  /// Saves the new ringing call and returns its id.
  Future<String> start(Call call);
  Future<void> accept(String callId, Map<String, dynamic> answer);

  /// [status] is declined, missed or ended.
  Future<void> finish(String callId, CallStatus status);
  Stream<Call?> watch(String callId);

  /// Every call of this member, newest first (also the call history).
  Stream<List<Call>> watchMine(String uid);
  Future<void> addCandidate(
    String callId, {
    required bool fromCaller,
    required Map<String, dynamic> candidate,
  });
  Stream<Map<String, dynamic>> watchCandidates(
    String callId, {
    required bool fromCaller,
  });
}
