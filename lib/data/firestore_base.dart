import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Shared base for the secondary-feature repositories in lib/data.
/// Lazy Firebase access: constructing a repository never touches
/// Firebase, so the object graph is safe to build in tests.
abstract class FirestoreRepository {
  FirebaseFirestore get db => FirebaseFirestore.instance;
  String? get uid {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  /// Doc snapshot -> plain map with the document id under '_id'.
  Map<String, dynamic> withId(DocumentSnapshot<Map<String, dynamic>> doc) => {
    '_id': doc.id,
    ...?doc.data(),
  };

  List<Map<String, dynamic>> sortedByCreatedDesc(
    List<Map<String, dynamic>> docs,
  ) {
    DateTime at(Map<String, dynamic> d) =>
        (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0);
    docs.sort((a, b) => at(b).compareTo(at(a)));
    return docs;
  }
}
