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
  Future<void> updateRole(String role) => _datasource.updateRole(role);
  @override
  Future<void> signOut() => _datasource.signOut();

  /// User-friendly message for a Firebase Auth error (Roman Urdu).
  static String message(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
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
          return error.message ?? 'Kuch masla aa gaya';
      }
    }
    return 'Kuch masla aa gaya. Dobara try karein.';
  }
}
