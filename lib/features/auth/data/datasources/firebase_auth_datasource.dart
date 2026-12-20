import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../../../../core/config/access_config.dart';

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

  List<String> get providerIds {
    try {
      return _auth.currentUser?.providerData
              .map((p) => p.providerId)
              .toList() ??
          const [];
    } catch (_) {
      return const [];
    }
  }

  bool get hasPasswordProvider => providerIds.contains('password');

  Future<Map<String, dynamic>> signIn(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final doc = await _db.collection('users').doc(cred.user!.uid).get();
    final data = doc.data();
    await _enforceNotBanned(data);
    final role = await _effectiveRole(email, data?['role'] as String?);
    await _enforceStudentEmail(role, email);
    return {
      'uid': cred.user!.uid,
      'email': email,
      'emailVerified': cred.user!.emailVerified,
      ...?data,
      'role': role,
    };
  }

  /// Student accounts are university-only: a student profile whose
  /// email is not .edu.pk is signed straight back out with a clear
  /// message. Clients and admins are unaffected.
  Future<void> _enforceStudentEmail(String? role, String email) async {
    if (role == 'student' && !AccessConfig.isUniversityEmail(email)) {
      await _auth.signOut();
      throw FirebaseAuthException(
        code: 'student-email-required',
        message: AccessConfig.studentEmailError,
      );
    }
  }

  /// Banned accounts never enter the app: an admin sets
  /// users/{uid}.banned = true (with banReason), and every sign-in
  /// path signs the user straight back out with a clear message.
  /// firestore.rules independently blocks all writes from a banned
  /// account, so bypassing this screen gains nothing.
  Future<void> _enforceNotBanned(Map<String, dynamic>? profile) async {
    if (AccessConfig.isBannedProfile(profile)) {
      final reason = AccessConfig.banReasonOf(profile);
      await signOut();
      throw FirebaseAuthException(
        code: 'account-banned',
        message: reason.isEmpty
            ? AccessConfig.bannedError
            : '${AccessConfig.bannedError} Reason: $reason',
      );
    }
  }

  /// App-entry check for a restored session (splash): returns the
  /// ban reason ('' when none was given) and signs the user out when
  /// the current account is banned; returns null when not banned.
  /// A profile that cannot be loaded does not lock anyone out here —
  /// firestore.rules still blocks a banned account's writes.
  Future<String?> currentBanReason() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      final doc = await _db.collection('users').doc(user.uid).get();
      final data = doc.data();
      if (!AccessConfig.isBannedProfile(data)) return null;
      final reason = AccessConfig.banReasonOf(data);
      await signOut();
      return reason;
    } catch (_) {
      return null;
    }
  }

  /// Admin allowlist: emails listed in Firestore config/admins
  /// (field `emails`) get admin portal access from their own
  /// profile, whatever their stored role says. Managed by Ali in
  /// Firebase Console; no app update needed to add/remove admins.
  Future<String?> _effectiveRole(String email, String? storedRole) async {
    if (storedRole == 'admin') return 'admin';
    if (AccessConfig.isAdminEmail(email)) return 'admin';
    try {
      final config = await _db
          .collection(AccessConfig.adminConfigCollection)
          .doc(AccessConfig.adminConfigDocument)
          .get();
      final emails =
          (config.data()?[AccessConfig.adminEmailsField] as List?)
              ?.map((e) => '$e')
              .toList() ??
          const <String>[];
      if (AccessConfig.isAdminEmail(email, emails)) return 'admin';
    } catch (_) {
      // Config doc missing/unreadable: fall back to the stored role.
    }
    return storedRole;
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    if (!AccessConfig.canRegisterAs(role, email)) {
      throw FirebaseAuthException(
        code: 'student-email-required',
        message: AccessConfig.studentEmailError,
      );
    }
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = cred.user!;
    // Send the verification email FIRST, before any profile writes:
    // if a later write fails, the user must still receive the link
    // (previously a Firestore/display-name failure silently stopped
    // the verification email from ever being sent).
    await _sendAuthEmail((settings) => user.sendEmailVerification(settings));
    await user.updateDisplayName(name);
    await _db.collection('users').doc(user.uid).set({
      'name': name,
      'email': email,
      'role': role == 'client'
          ? 'client'
          : 'student', // admin is assigned only via Firebase Console
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> resendVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      // Never report success when nothing was sent.
      throw FirebaseAuthException(
        code: 'no-current-user',
        message:
            'Please sign in again so we can resend the verification email.',
      );
    }
    await user.reload();
    if (_auth.currentUser?.emailVerified ?? false) return;
    await _sendAuthEmail(
      (settings) => _auth.currentUser!.sendEmailVerification(settings),
    );
  }

  Future<bool> checkVerified() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  /// Continue URL for auth emails: after resetting/verifying, the
  /// user lands back on the Talaash web app. The domain must be in
  /// Firebase Console -> Authentication -> Settings -> Authorized
  /// domains (talaash-app-amber.vercel.app was added 15 Dec 2026).
  static final ActionCodeSettings _actionSettings = ActionCodeSettings(
    url: 'https://aliraza0908.github.io/App_Project/',
    handleCodeInApp: false,
  );

  /// Sends an auth email with our continue URL. If Firebase rejects
  /// the URL (domain not authorized yet), retries without it so the
  /// email ALWAYS goes out — a missing continue URL must never
  /// break password reset or verification.
  Future<void> _sendAuthEmail(
    Future<void> Function(ActionCodeSettings?) send,
  ) async {
    await _auth.setLanguageCode('en');
    try {
      await send(_actionSettings);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'unauthorized-continue-uri' ||
          e.code == 'invalid-continue-uri' ||
          e.code == 'missing-continue-uri') {
        await send(null);
      } else {
        rethrow;
      }
    }
  }

  Future<void> sendReset(String email) => _sendAuthEmail(
    (settings) => _auth.sendPasswordResetEmail(
      email: email,
      actionCodeSettings: settings,
    ),
  );

  /// Deletes the account (Play Store requirement): re-authenticates
  /// first — with the password for email accounts, or by re-running
  /// the social provider flow for Google/Apple/GitHub accounts (they
  /// have no password to type) — then removes the profile document
  /// and its private subcollections, then deletes the Auth user.
  Future<void> deleteAccount(String password) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Please sign in again and try once more.',
      );
    }
    if (hasPasswordProvider) {
      if (user.email == null || password.isEmpty) {
        throw FirebaseAuthException(
          code: 'password-required',
          message: 'Enter your password to confirm account deletion.',
        );
      }
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: user.email!, password: password),
      );
    } else {
      await _reauthenticateWithProvider(user);
    }
    final uid = user.uid;
    for (final sub in [
      'notifications',
      'portfolio',
      'saved',
      'relations',
      'gigs',
    ]) {
      final docs = await _db.collection('users').doc(uid).collection(sub).get();
      for (final doc in docs.docs) {
        await doc.reference.delete();
      }
    }
    await _db.collection('users').doc(uid).delete();
    await user.delete();
  }

  /// Re-auth for social accounts: fresh provider credential, checked
  /// against the same uid so a different account can never confirm
  /// deletion of this one.
  Future<void> _reauthenticateWithProvider(User user) async {
    final providers = providerIds;
    try {
      if (providers.contains('google.com')) {
        if (kIsWeb) {
          await user.reauthenticateWithPopup(GoogleAuthProvider());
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
              code: 'reauth-failed',
              message:
                  'Could not confirm your Google account. Please sign out, sign in again, then delete the account.',
            );
          }
          await user.reauthenticateWithCredential(
            GoogleAuthProvider.credential(idToken: idToken),
          );
        }
      } else if (providers.contains('apple.com')) {
        await user.reauthenticateWithProvider(OAuthProvider('apple.com'));
      } else if (providers.contains('github.com')) {
        if (kIsWeb) {
          await user.reauthenticateWithPopup(GithubAuthProvider());
        } else {
          await user.reauthenticateWithProvider(GithubAuthProvider());
        }
      } else {
        throw FirebaseAuthException(
          code: 'reauth-unsupported',
          message:
              'Please sign out, sign in again, then delete the account so we can confirm it is really you.',
        );
      }
    } on FirebaseAuthException {
      rethrow;
    } catch (_) {
      throw FirebaseAuthException(
        code: 'reauth-failed',
        message:
            'Could not confirm your account. Please sign out, sign in again, then delete the account.',
      );
    }
    if (_auth.currentUser?.uid != user.uid) {
      throw FirebaseAuthException(
        code: 'reauth-mismatch',
        message:
            'That was a different account. Sign in with the account you want to delete and try again.',
      );
    }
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
      final oauth = OAuthProvider(
        'apple.com',
      ).credential(idToken: apple.identityToken, rawNonce: rawNonce);
      cred = await _auth.signInWithCredential(oauth);
      // Apple only shares the name on the very first sign-in.
      final fullName = [
        apple.givenName,
        apple.familyName,
      ].where((part) => part != null && part.isNotEmpty).join(' ');
      if (fullName.isNotEmpty &&
          (cred.user!.displayName == null || cred.user!.displayName!.isEmpty)) {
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

  /// GitHub sign-in via Firebase OAuth provider. Needs the GitHub
  /// provider enabled in Firebase Console (Authentication ->
  /// Sign-in method -> GitHub) with a GitHub OAuth app's client ID
  /// and secret; until then Firebase throws 'operation-not-allowed'
  /// and the UI shows a graceful message. The student .edu.pk rule
  /// is enforced exactly like Google/Apple.
  Future<Map<String, dynamic>> signInWithGitHub() async {
    final provider = GithubAuthProvider()
      ..addScope('user:email')
      ..addScope('read:user');
    final UserCredential cred;
    if (kIsWeb) {
      cred = await _auth.signInWithPopup(provider);
    } else {
      cred = await _auth.signInWithProvider(provider);
    }
    return _socialResult(cred.user!, 'github');
  }

  /// Existing profile -> straight in. No profile yet -> the UI asks the
  /// user to choose Student or Client, then [completeSocialSignUp]
  /// creates the document (same shape as email sign-up).
  Future<Map<String, dynamic>> _socialResult(User user, String provider) async {
    final doc = await _db.collection('users').doc(user.uid).get();
    final data = doc.data();
    // The AUTH email decides admin/student access — never the email
    // stored on the profile document, which the user can edit.
    final email = user.email ?? (data?['email'] as String?) ?? '';
    if (data != null) await _enforceNotBanned(data);
    final role = await _effectiveRole(email, data?['role'] as String?);
    if (data != null) await _enforceStudentEmail(role, email);
    return {
      'uid': user.uid,
      'name': (data?['name'] as String?) ?? user.displayName ?? '',
      'email': email,
      'provider': provider,
      'emailVerified': user.emailVerified,
      if (data != null) 'role': role,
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
    if (existing.exists) await _enforceNotBanned(existing.data());
    final safeRole = role == 'client' ? 'client' : 'student';
    if (!AccessConfig.canRegisterAs(safeRole, user.email ?? '')) {
      await _auth.signOut();
      throw FirebaseAuthException(
        code: 'student-email-required',
        message: AccessConfig.studentEmailError,
      );
    }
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
    final effective = await _effectiveRole(
      user.email ?? '',
      doc.data()?['role'] as String?,
    );
    return {
      'uid': user.uid,
      'email': user.email ?? '',
      'emailVerified': user.emailVerified,
      ...?doc.data(),
      'role': effective,
    };
  }

  String _randomNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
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
