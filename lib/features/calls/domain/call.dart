enum CallStatus { ringing, accepted, declined, missed, ended }

/// One audio or video call between two connected members.
class Call {
  const Call({
    required this.id,
    required this.callerId,
    required this.calleeId,
    required this.callerName,
    required this.calleeName,
    required this.video,
    this.status = CallStatus.ringing,
    this.createdAt,
    this.answeredAt,
    this.endedAt,
    this.offer,
    this.answer,
  });

  final String id, callerId, calleeId, callerName, calleeName;
  final bool video;
  final CallStatus status;
  final DateTime? createdAt, answeredAt, endedAt;
  final Map<String, dynamic>? offer, answer;

  Duration get duration => answeredAt == null || endedAt == null
      ? Duration.zero
      : endedAt!.difference(answeredAt!);

  String otherName(String uid) => uid == callerId ? calleeName : callerName;

  /// True while this phone should show the incoming call screen.
  /// Old calls that were never closed are ignored.
  bool isIncomingFor(String uid, DateTime now) =>
      calleeId == uid &&
      status == CallStatus.ringing &&
      (createdAt == null ||
          now.difference(createdAt!) < const Duration(minutes: 2));
}
