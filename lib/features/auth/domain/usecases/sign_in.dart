import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

/// Use case: one business action, callable like a function.
class SignIn {
  const SignIn(this._repository);
  final AuthRepository _repository;
  Future<AppUser> call(String email, String password) =>
      _repository.signIn(email, password);
}
