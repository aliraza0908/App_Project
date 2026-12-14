import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_base.dart';

/// reports/{id} — reporter creates/reads own; admins read/resolve all.
class ReportRepository extends FirestoreRepository {
  CollectionReference<Map<String, dynamic>> get _col => db.collection('reports');

  Stream<List<Map<String, dynamic>>> watchReports() => _col.snapshots().map(
      (snap) => sortedByCreatedDesc(snap.docs.map(withId).toList()));

  Future<String> createReport({required String reporterId, required String topic, String targetType = '', String targetId = ''}) async {
    final ref = await _col.add({
      'reporterId': reporterId,
      'topic': topic,
      'targetType': targetType,
      'targetId': targetId,
      'resolved': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> setResolved(String id, bool resolved) => _col.doc(id).update({
        'resolved': resolved,
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
