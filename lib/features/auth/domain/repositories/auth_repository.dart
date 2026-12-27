import '../entities/app_user.dart';
import '../entities/social_sign_in_result.dart';

/// Repository interface (domain layer). Presentation and use cases depend
/// on this abstraction only; the Firebase implementation lives in data/.
abstract class AuthRepository {
  String? get currentUid;
  Stream<String?> authStateChanges();
  Future<AppUser> signIn(String email, String password);
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    required String role,
    Map<String, dynamic> profile = const {},
  });
  Future<SocialSignInResult> signInWithGoogle();
  Future<SocialSignInResult> signInWithApple();
  Future<SocialSignInResult> signInWithGitHub();

  /// Creates the users/{uid} profile for a first-time social user after
  /// they choose Student or Client. Admin is never self-selected.
  Future<AppUser> completeSocialSignUp(String role);
  Future<void> resendVerification();
  Future<bool> checkVerified();
  Future<void> sendReset(String email);
  Future<void> deleteAccount(String password);
  Future<void> signOut();
}
