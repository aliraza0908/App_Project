import 'package:flutter/foundation.dart';
import '../data/repositories/auth_repository_impl.dart';
import '../domain/entities/app_user.dart';
import '../domain/entities/social_sign_in_result.dart';
import '../domain/usecases/account_actions.dart';
import '../domain/usecases/sign_in.dart';
import '../domain/usecases/sign_up.dart';
import '../domain/usecases/social_sign_in.dart';

/// ViewModel (MVVM): holds auth screen state (loading / error) and runs
/// use cases. Views only render state and forward taps — no Firebase here.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel({required SignIn signIn, required SignUp signUp, required SendPasswordReset sendReset, required CheckEmailVerified checkVerified, required SignOut signOut, required ResendVerification resendVerification, required DeleteAccount deleteAccount, required SignInWithGoogle signInWithGoogle, required SignInWithApple signInWithApple, required SignInWithGitHub signInWithGitHub, required CompleteSocialSignUp completeSocialSignUp})
      : _signIn = signIn,
        _signUp = signUp,
        _sendReset = sendReset,
        _checkVerified = checkVerified,
        _signOut = signOut,
        _resendVerification = resendVerification,
        _deleteAccount = deleteAccount,
        _signInWithGoogle = signInWithGoogle,
        _signInWithApple = signInWithApple,
        _signInWithGitHub = signInWithGitHub,
        _completeSocialSignUp = completeSocialSignUp;
  final SignIn _signIn;
  final SignUp _signUp;
  final SendPasswordReset _sendReset;
  final CheckEmailVerified _checkVerified;
  final SignOut _signOut;
  final ResendVerification _resendVerification;
  final DeleteAccount _deleteAccount;
  final SignInWithGoogle _signInWithGoogle;
  final SignInWithApple _signInWithApple;
  final SignInWithGitHub _signInWithGitHub;
  final CompleteSocialSignUp _completeSocialSignUp;

  bool loading = false;
  String? error;

  // Runs password sign-in while guarding duplicate submissions and mapping
  // failures for the UI; skipping the guard can send overlapping requests.
  Future<AppUser?> signIn(String email, String password) async {
    if (loading) return null;
    _setLoading(true);
    try {
      return await _signIn(email, password);
    } catch (e) {
      error = AuthRepositoryImpl.message(e);
      return null;
    } finally {
      _setLoading(false);
    }
  }

  Future<SocialSignInResult?> signInWithGoogle() => _social(_signInWithGoogle);

  Future<SocialSignInResult?> signInWithApple() => _social(_signInWithApple);

  Future<SocialSignInResult?> signInWithGitHub() => _social(_signInWithGitHub);

  // Shares loading and error handling across social providers; bypassing it
  // can leave OAuth screens without consistent progress or failure feedback.
  Future<SocialSignInResult?> _social(
      Future<SocialSignInResult> Function() action) async {
    if (loading) return null;
    _setLoading(true);
    try {
      return await action();
    } catch (e) {
      error = AuthRepositoryImpl.message(e);
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // Completes social registration with the chosen role; omitting this step can
  // leave a signed-in user without the app profile needed by role-gated flows.
  Future<AppUser?> completeSocialSignUp(String role) async {
    if (loading) return null;
    _setLoading(true);
    try {
      return await _completeSocialSignUp(role);
    } catch (e) {
      error = AuthRepositoryImpl.message(e);
      return null;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signUp({required String name, required String email, required String password, required String role, Map<String, dynamic> profile = const {}}) =>
      _run(() => _signUp(name: name, email: email, password: password, role: role, profile: profile));

  Future<bool> sendReset(String email) => _run(() => _sendReset(email));

  Future<bool> deleteAccount(String password) => _run(() => _deleteAccount(password));

  Future<bool> resendVerification() => _run(() => _resendVerification());

  // Refreshes email-verification status for gated screens; failing to check it
  // can let unverified accounts proceed or keep verified users blocked.
  Future<bool> checkVerified() async {
    if (loading) return false;
    _setLoading(true);
    try {
      return await _checkVerified();
    } catch (e) {
      error = AuthRepositoryImpl.message(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    try {
      await _signOut();
    } catch (_) {
      // Local session is cleared by the store either way.
    }
  }

  // Wraps simple auth actions in one loading/error lifecycle; without it,
  // repeated taps or unfinished loading state can confuse the user.
  Future<bool> _run(Future<void> Function() action) async {
    if (loading) return false;
    _setLoading(true);
    try {
      await action();
      return true;
    } catch (e) {
      error = AuthRepositoryImpl.message(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    loading = value;
    if (value) error = null;
    notifyListeners();
  }
}
