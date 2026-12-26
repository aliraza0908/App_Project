import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/call.dart';
import '../domain/call_repository.dart';

/// Signalling: the two phones exchange connection details through
/// calls/{callId}. Audio and video do not pass through Firestore.
class FirestoreCallRepository implements CallRepository {
  FirestoreCallRepository([FirebaseFirestore? db])
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _calls =>
      _db.collection('calls');

  CollectionReference<Map<String, dynamic>> _candidates(
          String callId, bool fromCaller) =>
      _calls
          .doc(callId)
          .collection(fromCaller ? 'callerCandidates' : 'calleeCandidates');

  @override
  Future<String> start(Call call) async {
    final doc = _calls.doc();
    await doc.set({
      'participants': [call.callerId, call.calleeId],
      'callerId': call.callerId,
      'calleeId': call.calleeId,
      'callerName': call.callerName,
      'calleeName': call.calleeName,
      'video': call.video,
      'status': CallStatus.ringing.name,
      'offer': call.offer,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  @override
  Future<void> accept(String callId, Map<String, dynamic> answer) =>
      _calls.doc(callId).update({
        'status': CallStatus.accepted.name,
        'answer': answer,
        'answeredAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> finish(String callId, CallStatus status) =>
      _calls.doc(callId).update({
        'status': status.name,
        'endedAt': FieldValue.serverTimestamp(),
      });

  @override
  Stream<Call?> watch(String callId) => _calls
      .doc(callId)
      .snapshots()
      .map((doc) => doc.exists ? _fromMap(doc.id, doc.data()!) : null);

  @override
  Stream<List<Call>> watchMine(String uid) => _calls
          .where('participants', arrayContains: uid)
          .snapshots()
          .map((snapshot) {
        final calls = [
          for (final doc in snapshot.docs) _fromMap(doc.id, doc.data())
        ];
        final now = DateTime.now();
        calls.sort(
            (a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
        return calls;
      });

  @override
  Future<void> addCandidate(String callId,
          {required bool fromCaller,
          required Map<String, dynamic> candidate}) =>
      _candidates(callId, fromCaller).add(candidate);

  @override
  Stream<Map<String, dynamic>> watchCandidates(String callId,
          {required bool fromCaller}) =>
      _candidates(callId, fromCaller).snapshots().expand((snapshot) => [
            for (final change in snapshot.docChanges)
              if (change.type == DocumentChangeType.added) change.doc.data()!
          ]);

  Call _fromMap(String id, Map<String, dynamic> data) {
    DateTime? time(String key) => (data[key] as Timestamp?)?.toDate();
    return Call(
      id: id,
      callerId: data['callerId'] as String,
      calleeId: data['calleeId'] as String,
      callerName: data['callerName'] as String? ?? '',
      calleeName: data['calleeName'] as String? ?? '',
      video: data['video'] == true,
      status: CallStatus.values.byName(data['status'] as String),
      createdAt: time('createdAt'),
      answeredAt: time('answeredAt'),
      endedAt: time('endedAt'),
      offer: data['offer'] as Map<String, dynamic>?,
      answer: data['answer'] as Map<String, dynamic>?,
    );
  }
}
