import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/application.dart';
import '../models/application_model.dart';

/// Datasource: applications/{id} — readable by applicant and owner only
/// (enforced again in firestore.rules).
class ApplicationFirestoreDatasource {
  ApplicationFirestoreDatasource({FirebaseFirestore? firestore}) : _dbOverride = firestore;
  final FirebaseFirestore? _dbOverride;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection('applications');

  Future<String> apply(Application application) async {
    final ref = await _col.add({
      ...ApplicationModel.fromEntity(application).toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Stream<List<Application>> watchMine(String uid) => _watch('applicantId', uid);
  Stream<List<Application>> watchReceived(String uid) => _watch('ownerId', uid);

  Stream<List<Application>> _watch(String field, String uid) {
    // No orderBy: avoids a composite-index requirement; sort in memory.
    return _col.where(field, isEqualTo: uid).snapshots().map((snap) {
      final list = snap.docs.map((d) => ApplicationModel.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return list;
    });
  }

  Future<void> updateStatus(String id, String status) => _col.doc(id).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> updatePaymentStatus(String id, String paymentStatus) =>
      _col.doc(id).update({
        'paymentStatus': paymentStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
