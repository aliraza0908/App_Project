import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/firebase_auth_datasource.dart';

/// Repository implementation: adapts the Firebase datasource to the
/// domain interface and converts raw maps into [AppUser] entities.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._datasource);
  final FirebaseAuthDatasource _datasource;

  @override
  String? get currentUid => _datasource.currentUid;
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
    );
  }

  @override
  Future<void> signUp({required String name, required String email, required String password, required String role}) =>
      _datasource.signUp(name: name, email: email, password: password, role: role);
  @override
  Future<void> resendVerification() => _datasource.resendVerification();
  @override
  Future<bool> checkVerified() => _datasource.checkVerified();
  @override
  Future<void> sendReset(String email) => _datasource.sendReset(email);
  @override
  Future<void> deleteAccount(String password) => _datasource.deleteAccount(password);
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
        case 'no-current-user':
          return error.message ?? 'Please sign in again and try once more.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait and try again.';
        case 'network-request-failed':
          return 'Check your internet connection.';
        default:
          return error.message ?? 'Something went wrong. Please try again.';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}
