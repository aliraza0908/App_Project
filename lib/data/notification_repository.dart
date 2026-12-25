import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_base.dart';

/// users/{uid}/notifications/{id} — owner only.
class NotificationRepository extends FirestoreRepository {
  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      db.collection('users').doc(uid).collection('notifications');

  Stream<List<Map<String, dynamic>>> watchNotifications(String uid) =>
      _col(uid).limit(100).snapshots().map((snap) => sortedByCreatedDesc(
          snap.docs.map(withId).where((d) => d['read'] != true).toList()));

  Future<void> add(String uid, String title,
          {String route = '/notifications', String? actorId,
           String? actorName, String? actorPhoto}) =>
      _col(uid).add({
        'title': title,
        'route': route,
        'actorId': actorId,
        'actorName': actorName,
        'actorPhoto': actorPhoto,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> markAllRead(String uid) async {
    final snap = await _col(uid).where('read', isEqualTo: false).get();
    final batch = db.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'read': true});
    }
    await batch.commit();
  }
}
