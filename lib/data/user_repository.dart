import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_base.dart';

/// users/{uid} profiles — signed-in users read (people discovery),
/// only the owner writes their own document.
class UserRepository extends FirestoreRepository {
  Stream<List<Map<String, dynamic>>> watchUsers() => db
      .collection('users')
      .limit(200)
      .snapshots()
      .map((snap) => snap.docs.map(withId).toList());

  Future<Map<String, dynamic>?> fetchProfile(String uid) async {
    final doc = await db.collection('users').doc(uid).get();
    return doc.exists ? withId(doc) : null;
  }

  Future<void> updateProfile(String uid, Map<String, dynamic> fields) =>
      db.collection('users').doc(uid).set(
        {...fields, 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
}
