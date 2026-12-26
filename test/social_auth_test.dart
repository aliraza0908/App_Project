import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:talaash_app/features/auth/domain/entities/app_user.dart';
import 'package:talaash_app/features/auth/domain/entities/social_sign_in_result.dart';
import 'package:talaash_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:talaash_app/features/auth/domain/usecases/account_actions.dart';
import 'package:talaash_app/features/auth/domain/usecases/sign_in.dart';
import 'package:talaash_app/features/auth/domain/usecases/sign_up.dart';
import 'package:talaash_app/features/auth/domain/usecases/social_sign_in.dart';
import 'package:talaash_app/features/auth/presentation/auth_view_model.dart';

class FakeAuthRepository implements AuthRepository {
  SocialSignInResult googleResult = const SocialSignInResult(
    uid: 'u1',
    name: 'Test User',
    email: 'test@example.com',
    provider: 'google',
  );
  Object? googleError;
  String? completedRole;
  String? resetEmail;

  @override
  String? get currentUid => null;
  @override
  Stream<String?> authStateChanges() => const Stream.empty();
  @override
  Future<AppUser> signIn(String email, String password) =>
      throw UnimplementedError();
  @override
  Future<void> signUp(
          {required String name,
          required String email,
          required String password,
          required String role,
          Map<String, dynamic> profile = const {}}) =>
      throw UnimplementedError();
  @override
  Future<SocialSignInResult> signInWithGoogle() async {
    if (googleError != null) throw googleError!;
    return googleResult;
  }

  @override
  Future<SocialSignInResult> signInWithApple() async =>
      const SocialSignInResult(
        uid: 'u2',
        name: 'Apple User',
        email: 'apple@example.com',
        provider: 'apple',
        user: AppUser(
            uid: 'u2',
            name: 'Apple User',
            email: 'apple@example.com',
            role: 'client',
            emailVerified: true),
      );
  @override
  Future<SocialSignInResult> signInWithGitHub() async =>
      const SocialSignInResult(
        uid: 'u3',
        name: 'GitHub User',
        email: 'dev@example.com',
        provider: 'github',
      );
  @override
  Future<AppUser> completeSocialSignUp(String role) async {
    completedRole = role;
    return AppUser(
        uid: 'u1',
        name: 'Test User',
        email: 'test@example.com',
        role: role == 'client' ? 'client' : 'student',
        emailVerified: true);
  }

  @override
  Future<void> sendReset(String email) async => resetEmail = email;
  @override
  Future<void> resendVerification() async {}
  @override
  Future<bool> checkVerified() async => true;
  @override
  Future<void> deleteAccount(String password) async {}
  @override
  Future<void> signOut() async {}
}

AuthViewModel vmFor(FakeAuthRepository repo) => AuthViewModel(
      signIn: SignIn(repo),
      signUp: SignUp(repo),
      sendReset: SendPasswordReset(repo),
      checkVerified: CheckEmailVerified(repo),
      signOut: SignOut(repo),
      resendVerification: ResendVerification(repo),
      deleteAccount: DeleteAccount(repo),
      signInWithGoogle: SignInWithGoogle(repo),
      signInWithApple: SignInWithApple(repo),
      signInWithGitHub: SignInWithGitHub(repo),
      completeSocialSignUp: CompleteSocialSignUp(repo),
    );

void main() {
  test('forgot password sends reset to the entered email', () async {
    final repo = FakeAuthRepository();
    final vm = vmFor(repo);
    final ok = await vm.sendReset('student@cuisahiwal.edu.pk');
    expect(ok, isTrue);
    expect(repo.resetEmail, 'student@cuisahiwal.edu.pk');
  });

  test('GitHub sign-in returns a social result needing role', () async {
    final vm = vmFor(FakeAuthRepository());
    final result = await vm.signInWithGitHub();
    expect(result, isNotNull);
    expect(result!.provider, 'github');
    expect(result.needsRole, isTrue);
  });

  group('Social sign-in', () {
    test('first-time Google user needs role selection', () async {
      final vm = vmFor(FakeAuthRepository());
      final result = await vm.signInWithGoogle();
      expect(result, isNotNull);
      expect(result!.needsRole, isTrue);
      expect(result.user, isNull);
    });

    test('existing Apple user goes straight in with stored role', () async {
      final vm = vmFor(FakeAuthRepository());
      final result = await vm.signInWithApple();
      expect(result!.needsRole, isFalse);
      expect(result.user!.role, 'client');
    });

    test('completing sign-up stores chosen role, never admin', () async {
      final repo = FakeAuthRepository();
      final vm = vmFor(repo);
      final user = await vm.completeSocialSignUp('client');
      expect(user!.role, 'client');
      expect(repo.completedRole, 'client');
    });

    test('provider-not-enabled error becomes a graceful message', () async {
      final repo = FakeAuthRepository()
        ..googleError = FirebaseAuthException(code: 'operation-not-allowed');
      final vm = vmFor(repo);
      final result = await vm.signInWithGoogle();
      expect(result, isNull);
      expect(vm.error, contains('not enabled yet'));
    });

    test('cancelled popup maps to a calm message', () {
      expect(
        AuthRepositoryImpl.message(
            FirebaseAuthException(code: 'popup-closed-by-user')),
        'Sign-in was cancelled.',
      );
    });
  });
}
