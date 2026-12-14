import '../entities/app_user.dart';

/// Repository interface (domain layer). Presentation and use cases depend
/// on this abstraction only; the Firebase implementation lives in data/.
abstract class AuthRepository {
  String? get currentUid;
  Stream<String?> authStateChanges();
  Future<AppUser> signIn(String email, String password);
  Future<void> signUp({required String name, required String email, required String password, required String role});
  Future<void> resendVerification();
  Future<bool> checkVerified();
  Future<void> sendReset(String email);
  Future<void> deleteAccount(String password);
  Future<void> signOut();
}
