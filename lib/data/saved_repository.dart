import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_base.dart';

/// users/{uid}/saved/{type_targetId} — bookmarks, owner only.
class SavedRepository extends FirestoreRepository {
  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      db.collection('users').doc(uid).collection('saved');

  Stream<List<Map<String, dynamic>>> watchSaved(String uid) =>
      _col(uid).snapshots().map((snap) => snap.docs.map(withId).toList());

  Future<void> setSaved(String uid, String type, String targetId, bool saved) {
    final ref = _col(uid).doc('${type}_$targetId');
    if (!saved) return ref.delete();
    return ref.set({
      'type': type,
      'targetId': targetId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Connections / shortlist / blocked flags: users/{uid}/relations/{memberUid}
  CollectionReference<Map<String, dynamic>> _relations(String uid) =>
      db.collection('users').doc(uid).collection('relations');

  Stream<List<Map<String, dynamic>>> watchRelations(String uid) =>
      _relations(uid).snapshots().map((snap) => snap.docs.map(withId).toList());

  Future<void> setRelation(
    String uid,
    String memberUid,
    String field,
    bool value,
  ) => _relations(
    uid,
  ).doc(memberUid).set({field: value}, SetOptions(merge: true));
}
