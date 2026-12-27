import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_base.dart';

/// projects/{id} — signed-in users read; only the owner writes.
class ProjectRepository extends FirestoreRepository {
  CollectionReference<Map<String, dynamic>> get _col =>
      db.collection('projects');

  Stream<List<Map<String, dynamic>>> watchProjects() => _col
      .limit(100)
      .snapshots()
      .map((snap) => sortedByCreatedDesc(snap.docs.map(withId).toList()));

  Future<String> createProject({
    required String ownerId,
    required String ownerName,
    required String title,
    required String category,
    required int budget,
    required String description,
  }) async {
    final ref = await _col.add({
      'ownerId': ownerId,
      'ownerName': ownerName,
      'title': title,
      'category': category,
      'budget': budget,
      'description': description,
      'status': 'Open',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> updateProject(
    String id, {
    required String title,
    required String category,
    required int budget,
    required String description,
  }) => _col.doc(id).update({
    'title': title,
    'category': category,
    'budget': budget,
    'description': description,
    'updatedAt': FieldValue.serverTimestamp(),
  });

  Future<void> setStatus(String id, String status) => _col.doc(id).update({
    'status': status,
    'updatedAt': FieldValue.serverTimestamp(),
  });

  Future<void> deleteProject(String id) => _col.doc(id).delete();
}
