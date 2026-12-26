import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/social_sign_in_result.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/firebase_auth_datasource.dart';

/// Repository implementation: adapts the Firebase datasource to the
/// domain interface and converts raw maps into [AppUser] entities.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._datasource);
  final FirebaseAuthDatasource _datasource;

  @override
  String? get currentUid => _datasource.currentUid;
  List<String> get providerIds => _datasource.providerIds;
  @override
  Stream<String?> authStateChanges() => _datasource.authStateChanges();

  @override
  Future<AppUser> signIn(String email, String password) async {
    final map = await _datasource.signIn(email, password);
    return AppUser(
      uid: map['uid'] as String? ?? '',
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? email,
      role: map['role'] as String? ?? 'student',
      emailVerified: map['emailVerified'] as bool? ?? false,
      banned: map['banned'] == true || map['accountStatus'] == 'banned',
      banReason: map['banReason'] as String? ?? '',
    );
  }

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    required String role,
    Map<String, dynamic> profile = const {},
  }) => _datasource.signUp(
    name: name,
    email: email,
    password: password,
    role: role,
    profile: profile,
  );
  @override
  Future<SocialSignInResult> signInWithGoogle() async =>
      _social(await _datasource.signInWithGoogle());

  @override
  Future<SocialSignInResult> signInWithApple() async =>
      _social(await _datasource.signInWithApple());

  @override
  Future<SocialSignInResult> signInWithGitHub() async =>
      _social(await _datasource.signInWithGitHub());

  @override
  Future<AppUser> completeSocialSignUp(String role) async {
    final map = await _datasource.completeSocialSignUp(role);
    return AppUser(
      uid: map['uid'] as String? ?? '',
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      role: map['role'] as String? ?? 'student',
      emailVerified: map['emailVerified'] as bool? ?? false,
      banned: map['banned'] == true || map['accountStatus'] == 'banned',
      banReason: map['banReason'] as String? ?? '',
    );
  }

  SocialSignInResult _social(Map<String, dynamic> map) {
    final needsRole = map['needsRole'] as bool? ?? false;
    return SocialSignInResult(
      uid: map['uid'] as String? ?? '',
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      provider: map['provider'] as String? ?? '',
      user: needsRole
          ? null
          : AppUser(
              uid: map['uid'] as String? ?? '',
              name: map['name'] as String? ?? '',
              email: map['email'] as String? ?? '',
              role: map['role'] as String? ?? 'student',
              emailVerified: map['emailVerified'] as bool? ?? false,
              banned: map['banned'] == true || map['accountStatus'] == 'banned',
              banReason: map['banReason'] as String? ?? '',
            ),
    );
  }

  @override
  Future<void> resendVerification() => _datasource.resendVerification();
  @override
  Future<bool> checkVerified() => _datasource.checkVerified();
  @override
  Future<void> sendReset(String email) => _datasource.sendReset(email);
  @override
  Future<void> deleteAccount(String password) =>
      _datasource.deleteAccount(password);
  @override
  Future<void> signOut() => _datasource.signOut();

  /// User-friendly message for a Firebase Auth error.
  static String message(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'email-already-in-use':
          return 'This email is already registered. Try signing in.';
        case 'invalid-email':
          return 'That email address is not valid.';
        case 'weak-password':
          return 'Password is too weak. Use at least 8 characters.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email or password is incorrect.';
        case 'password-required':
        case 'reauth-failed':
        case 'reauth-unsupported':
        case 'reauth-mismatch':
          return error.message ?? 'Please sign in again and try once more.';
        case 'requires-recent-login':
          return 'For security, please sign out, sign in again, then try deleting the account.';
        case 'no-current-user':
          return error.message ?? 'Please sign in again and try once more.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait and try again.';
        case 'network-request-failed':
          return 'Check your internet connection.';
        case 'operation-not-allowed':
          return 'This sign-in method is not enabled yet. Please try another way to sign in.';
        case 'unauthorized-domain':
        case 'unauthorized-continue-uri':
        case 'invalid-continue-uri':
        case 'missing-continue-uri':
          return 'This website address is not authorized for sign-in emails yet. Please contact the Talaash team.';
        case 'popup-closed-by-user':
        case 'cancelled-popup-request':
        case 'user-cancelled':
          return 'Sign-in was cancelled.';
        case 'account-exists-with-different-credential':
          return 'An account already exists with this email using a different sign-in method. Please sign in with that method.';
        case 'account-banned':
          return error.message ??
              'Your Talaash account has been suspended by an administrator.';
        case 'roll-already-registered':
          return error.message ??
              'This roll number is already registered at this institute.';
        case 'student-email-required':
          return error.message ??
              'Students must register with their university email (.edu.pk)';
        case 'google-no-id-token':
          return error.message ??
              'Google sign-in is not fully configured yet. Please use email sign-in for now.';
        default:
          // Include the code so a failure is diagnosable from a
          // screenshot instead of a mystery "something went wrong".
          return 'Something went wrong (${error.code}). Please try again.';
      }
    }
    final text = error.toString().toLowerCase();
    if (text.contains('canceled') || text.contains('cancelled')) {
      return 'Sign-in was cancelled.';
    }
    if (text.contains('not available') || text.contains('notavailable')) {
      return 'This sign-in option is not available on this device yet. Please use email sign-in for now.';
    }
    return 'Something went wrong. Please try again.';
  }
}

/// Verification-gate helpers as an extension, so the domain interface
/// (and test fakes implementing it) stay unchanged. Social-only
/// accounts have no password to verify against; the gate applies to
/// password accounts whose email is not verified yet.
extension AuthRepositoryGate on AuthRepository {
  List<String> get providerIds => this is AuthRepositoryImpl
      ? (this as AuthRepositoryImpl).providerIds
      : const [];

  bool get hasPasswordProvider => providerIds.contains('password');

  /// Ban reason when the restored session belongs to a banned
  /// account (the datasource signs it out), else null. '' means
  /// banned without a recorded reason.
  Future<String?> bannedReason() async => this is AuthRepositoryImpl
      ? (this as AuthRepositoryImpl)._datasource.currentBanReason()
      : null;

  Future<bool> needsEmailVerification() async {
    if (currentUid == null) return false;
    if (!hasPasswordProvider) return false;
    return !(await checkVerified());
  }
}
