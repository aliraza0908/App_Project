import '../repositories/auth_repository.dart';

class SignUp {
  const SignUp(this._repository);
  final AuthRepository _repository;
  Future<void> call({
    required String name,
    required String email,
    required String password,
    required String role,
    Map<String, dynamic> profile = const {},
  }) => _repository.signUp(
    name: name,
    email: email,
    password: password,
    role: role,
    profile: profile,
  );
}
