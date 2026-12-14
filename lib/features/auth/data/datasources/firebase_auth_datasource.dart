import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Datasource (data layer): the only place that talks to Firebase Auth
/// and the users/{uid} profile document for authentication.
class FirebaseAuthDatasource {
  FirebaseAuthDatasource({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _authOverride = auth,
        _dbOverride = firestore;
  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _dbOverride;
  // Lazy getters: constructing the datasource never touches Firebase,
  // so unit tests can build the object graph without a Firebase app.
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  String? get currentUid {
    try {
      return _auth.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  Stream<String?> authStateChanges() =>
      _auth.authStateChanges().map((user) => user?.uid);

  Future<Map<String, dynamic>> signIn(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
    final doc = await _db.collection('users').doc(cred.user!.uid).get();
    return {'uid': cred.user!.uid, 'email': email, ...?doc.data()};
  }

  Future<void> signUp({required String name, required String email, required String password, required String role}) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    final user = cred.user!;
    await user.updateDisplayName(name);
    await _db.collection('users').doc(user.uid).set({
      'name': name,
      'email': email,
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await user.sendEmailVerification();
  }

  Future<void> resendVerification() async => _auth.currentUser?.sendEmailVerification();

  Future<bool> checkVerified() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<void> sendReset(String email) => _auth.sendPasswordResetEmail(email: email);

  Future<void> updateRole(String role) async {
    final uid = currentUid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).update({'role': role});
  }

  Future<void> signOut() => _auth.signOut();
}
