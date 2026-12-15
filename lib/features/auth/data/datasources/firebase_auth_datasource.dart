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
    return {'uid': cred.user!.uid, 'email': email,
      'emailVerified': cred.user!.emailVerified, ...?doc.data()};
  }

  Future<void> signUp({required String name, required String email, required String password, required String role}) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    final user = cred.user!;
    // Send the verification email FIRST, before any profile writes:
    // if a later write fails, the user must still receive the link
    // (previously a Firestore/display-name failure silently stopped
    // the verification email from ever being sent).
    await _auth.setLanguageCode('en');
    await user.sendEmailVerification();
    await user.updateDisplayName(name);
    await _db.collection('users').doc(user.uid).set({
      'name': name,
      'email': email,
      'role': role == 'client' ? 'client' : 'student', // admin is assigned only via Firebase Console
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> resendVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      // Never report success when nothing was sent.
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Please sign in again so we can resend the verification email.',
      );
    }
    await user.reload();
    if (_auth.currentUser?.emailVerified ?? false) return;
    await _auth.setLanguageCode('en');
    await _auth.currentUser!.sendEmailVerification();
  }

  Future<bool> checkVerified() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  Future<void> sendReset(String email) async {
    await _auth.setLanguageCode('en');
    await _auth.sendPasswordResetEmail(email: email);
  }

  /// Deletes the account (Play Store requirement): re-authenticates with
  /// the password, removes the profile document and its private
  /// subcollections, then deletes the Firebase Auth user.
  Future<void> deleteAccount(String password) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw FirebaseAuthException(code: 'no-current-user');
    }
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: user.email!, password: password),
    );
    final uid = user.uid;
    for (final sub in ['notifications', 'portfolio', 'saved', 'relations', 'gigs']) {
      final docs = await _db.collection('users').doc(uid).collection(sub).get();
      for (final doc in docs.docs) {
        await doc.reference.delete();
      }
    }
    await _db.collection('users').doc(uid).delete();
    await user.delete();
  }

  Future<void> signOut() => _auth.signOut();
}
