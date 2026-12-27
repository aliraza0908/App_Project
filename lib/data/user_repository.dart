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

  /// Private contact docs: email in private/contact, phone in
  /// private/phone. Never on the signed-in-readable profile doc;
  /// firestore.rules gates reads by the owner's contactPrivacy
  /// (and showPhone for the phone doc).
  Future<Map<String, dynamic>?> fetchPrivateDoc(
    String uid,
    String docId,
  ) async {
    final doc = await db
        .collection('users')
        .doc(uid)
        .collection('private')
        .doc(docId)
        .get();
    return doc.exists ? doc.data() : null;
  }

  Future<void> savePrivateContact(
    String uid, {
    String? email,
    String? phone,
  }) async {
    final batch = db.batch();
    final base = db.collection('users').doc(uid).collection('private');
    if (email != null) {
      batch.set(base.doc('contact'), {
        'email': email,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    if (phone != null) {
      batch.set(base.doc('phone'), {
        'phone': phone,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    await batch.commit();
  }
}
