import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_base.dart';

/// users/{uid}/portfolio/{id} — owner writes; signed-in users may read
/// (portfolio is a showcase), enforced in firestore.rules.
class PortfolioRepository extends FirestoreRepository {
  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      db.collection('users').doc(uid).collection('portfolio');

  Stream<List<Map<String, dynamic>>> watchPortfolio(String uid) => _col(uid)
      .snapshots()
      .map((snap) => sortedByCreatedDesc(snap.docs.map(withId).toList()));

  Future<String> add(
    String uid,
    String title,
    String description, {
    String imageUrl = '',
  }) async {
    final ref = await _col(uid).add({
      'title': title,
      'description': description,
      'imageUrl': imageUrl,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> remove(String uid, String id) => _col(uid).doc(id).delete();
}
