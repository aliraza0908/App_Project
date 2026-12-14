import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthRepository {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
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

  /// Profile (name, email, role...) wapas karta hai
  Future<Map<String, dynamic>> signIn(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final doc = await _db.collection('users').doc(cred.user!.uid).get();
    return doc.data() ?? {'role': 'student'};
  }

  Future<void> resendVerification() async {
    await _auth.currentUser?.sendEmailVerification();
  }

  Future<bool> checkVerified() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<void> sendReset(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  Future<void> updateRole(String role) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).update({'role': role});
  }

  Future<void> signOut() => _auth.signOut();

  static String message(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Ye email pehle se registered hai';
      case 'invalid-email':
        return 'Email address sahi nahi hai';
      case 'weak-password':
        return 'Password kamzor hai';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email ya password galat hai';
      case 'too-many-requests':
        return 'Bohat zyada koshishein, thori der baad try karein';
      case 'network-request-failed':
        return 'Internet connection check karein';
      default:
        return e.message ?? 'Kuch masla aa gaya';
    }
  }
}