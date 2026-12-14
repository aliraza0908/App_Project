import '../repositories/auth_repository.dart';

class SignUp {
  const SignUp(this._repository);
  final AuthRepository _repository;
  Future<void> call({required String name, required String email, required String password, required String role}) =>
      _repository.signUp(name: name, email: email, password: password, role: role);
}
