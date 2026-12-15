import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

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

  // ---- Google / Apple sign-in -------------------------------------
  // Web uses Firebase popup providers. Android Google uses the native
  // google_sign_in flow; iOS/macOS Apple uses the native sheet. If a
  // provider is not enabled in the Firebase console yet, Firebase
  // throws 'operation-not-allowed' and the UI shows a graceful message
  // instead of crashing.

  /// Web OAuth client ID (google-services.json oauth_client type 3),
  /// created when the Google provider is enabled in Firebase Console.
  /// Android needs it as serverClientId to receive an ID token.
  static const String? googleServerClientId = null;

  bool _googleReady = false;

  Future<Map<String, dynamic>> signInWithGoogle() async {
    final UserCredential cred;
    if (kIsWeb) {
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..addScope('profile')
        ..setCustomParameters({'prompt': 'select_account'});
      cred = await _auth.signInWithPopup(provider);
    } else {
      if (!_googleReady) {
        await GoogleSignIn.instance.initialize(
          serverClientId: googleServerClientId,
        );
        _googleReady = true;
      }
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const ['email', 'profile'],
      );
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw FirebaseAuthException(
          code: 'google-no-id-token',
          message:
              'Google sign-in is not fully configured yet. Please use email sign-in for now.',
        );
      }
      cred = await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
    }
    return _socialResult(cred.user!, 'google');
  }

  Future<Map<String, dynamic>> signInWithApple() async {
    final UserCredential cred;
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      final rawNonce = _randomNonce();
      final apple = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: sha256.convert(utf8.encode(rawNonce)).toString(),
      );
      final oauth = OAuthProvider('apple.com').credential(
        idToken: apple.identityToken,
        rawNonce: rawNonce,
      );
      cred = await _auth.signInWithCredential(oauth);
      // Apple only shares the name on the very first sign-in.
      final fullName = [apple.givenName, apple.familyName]
          .where((part) => part != null && part.isNotEmpty)
          .join(' ');
      if (fullName.isNotEmpty &&
          (cred.user!.displayName == null ||
              cred.user!.displayName!.isEmpty)) {
        await cred.user!.updateDisplayName(fullName);
      }
    } else if (kIsWeb) {
      final provider = OAuthProvider('apple.com')
        ..addScope('email')
        ..addScope('name');
      cred = await _auth.signInWithPopup(provider);
    } else {
      final provider = OAuthProvider('apple.com')
        ..addScope('email')
        ..addScope('name');
      cred = await _auth.signInWithProvider(provider);
    }
    return _socialResult(cred.user!, 'apple');
  }

  /// Existing profile -> straight in. No profile yet -> the UI asks the
  /// user to choose Student or Client, then [completeSocialSignUp]
  /// creates the document (same shape as email sign-up).
  Future<Map<String, dynamic>> _socialResult(
      User user, String provider) async {
    final doc = await _db.collection('users').doc(user.uid).get();
    final data = doc.data();
    return {
      'uid': user.uid,
      'name': (data?['name'] as String?) ?? user.displayName ?? '',
      'email': (data?['email'] as String?) ?? user.email ?? '',
      'provider': provider,
      'emailVerified': user.emailVerified,
      if (data != null) 'role': data['role'],
      'needsRole': data == null,
    };
  }

  Future<Map<String, dynamic>> completeSocialSignUp(String role) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Please sign in again and try once more.',
      );
    }
    final ref = _db.collection('users').doc(user.uid);
    final existing = await ref.get();
    final safeRole = role == 'client' ? 'client' : 'student';
    if (!existing.exists) {
      await ref.set({
        'name': user.displayName ?? (user.email ?? '').split('@').first,
        'email': user.email ?? '',
        'role': safeRole, // admin is assigned only via Firebase Console
        if (user.photoURL != null) 'photoUrl': user.photoURL,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    final doc = await ref.get();
    return {
      'uid': user.uid,
      'email': user.email ?? '',
      'emailVerified': user.emailVerified,
      ...?doc.data(),
    };
  }

  String _randomNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
        length, (_) => charset[random.nextInt(charset.length)]).join();
  }

  Future<void> signOut() async {
    if (!kIsWeb) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Google session may not exist (email/Apple user) — ignore.
      }
    }
    await _auth.signOut();
  }
}
