import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_base.dart';

/// reports/{id} — reporter creates/reads own; admins read/resolve all.
class ReportRepository extends FirestoreRepository {
  CollectionReference<Map<String, dynamic>> get _col =>
      db.collection('reports');

  Stream<List<Map<String, dynamic>>> watchReports() => _col.snapshots().map(
    (snap) => sortedByCreatedDesc(snap.docs.map(withId).toList()),
  );

  Future<String> createReport({
    required String reporterId,
    required String topic,
    String targetType = '',
    String targetId = '',
  }) async {
    final ref = await _col.add({
      'reporterId': reporterId,
      'topic': topic,
      'targetType': targetType,
      'targetId': targetId,
      'status': 'pending',
      'resolved': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Report a feed post. Canonical shape for admin moderation:
  /// {reporterId, postId, reason, status: 'pending', createdAt}.
  /// topic/targetType/targetId/resolved are also written so the
  /// existing reports rules (topic required) and admin screens
  /// keep working unchanged.
  Future<String> createPostReport({
    required String reporterId,
    required String postId,
    required String reason,
  }) async {
    final cleanReason = reason.trim();
    final topic = 'Post report: $cleanReason';
    final ref = await _col.add({
      'reporterId': reporterId,
      'postId': postId,
      'reason': cleanReason,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'topic': topic.length <= 300 ? topic : topic.substring(0, 300),
      'targetType': 'post',
      'targetId': postId,
      'resolved': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> setResolved(String id, bool resolved) => _col.doc(id).update({
    'resolved': resolved,
    'updatedAt': FieldValue.serverTimestamp(),
  });
}
