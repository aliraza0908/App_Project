import '../entities/app_user.dart';
import '../entities/social_sign_in_result.dart';
import '../repositories/auth_repository.dart';

/// Use cases: Google / Apple sign-in and first-time role completion.
class SignInWithGoogle {
  const SignInWithGoogle(this._repository);
  final AuthRepository _repository;
  Future<SocialSignInResult> call() => _repository.signInWithGoogle();
}

class SignInWithApple {
  const SignInWithApple(this._repository);
  final AuthRepository _repository;
  Future<SocialSignInResult> call() => _repository.signInWithApple();
}

class SignInWithGitHub {
  const SignInWithGitHub(this._repository);
  final AuthRepository _repository;
  Future<SocialSignInResult> call() => _repository.signInWithGitHub();
}

class CompleteSocialSignUp {
  const CompleteSocialSignUp(this._repository);
  final AuthRepository _repository;
  Future<AppUser> call(String role) => _repository.completeSocialSignUp(role);
}
