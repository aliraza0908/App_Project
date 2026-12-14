import '../repositories/auth_repository.dart';

/// Smaller account actions grouped as use cases over the same repository.
class SendPasswordReset {
  const SendPasswordReset(this._repository);
  final AuthRepository _repository;
  Future<void> call(String email) => _repository.sendReset(email);
}

class CheckEmailVerified {
  const CheckEmailVerified(this._repository);
  final AuthRepository _repository;
  Future<bool> call() => _repository.checkVerified();
}

class SignOut {
  const SignOut(this._repository);
  final AuthRepository _repository;
  Future<void> call() => _repository.signOut();
}

class DeleteAccount {
  const DeleteAccount(this._repository);
  final AuthRepository _repository;
  Future<void> call(String password) => _repository.deleteAccount(password);
}

class ResendVerification {
  const ResendVerification(this._repository);
  final AuthRepository _repository;
  Future<void> call() => _repository.resendVerification();
}
