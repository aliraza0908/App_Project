import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/core/theme.dart';
import 'package:talaash_app/data/store.dart';
import 'package:talaash_app/features/applications/presentation/applications_view_model.dart';
import 'package:talaash_app/features/auth/domain/usecases/account_actions.dart';
import 'package:talaash_app/features/auth/domain/usecases/sign_in.dart';
import 'package:talaash_app/features/auth/domain/usecases/sign_up.dart';
import 'package:talaash_app/features/auth/domain/usecases/social_sign_in.dart';
import 'package:talaash_app/features/auth/presentation/auth_view_model.dart';
import 'package:talaash_app/features/gigs/presentation/gigs_view_model.dart';
import 'package:talaash_app/features/messages/presentation/messages_view_model.dart';
import 'package:talaash_app/features/student/presentation/my_profile.dart';

Widget _app(TalaashStore store) => TalaashScope(
      store: store,
      authViewModel: AuthViewModel(
        signIn: SignIn(store.authRepository),
        signUp: SignUp(store.authRepository),
        sendReset: SendPasswordReset(store.authRepository),
        checkVerified: CheckEmailVerified(store.authRepository),
        signOut: SignOut(store.authRepository),
        resendVerification: ResendVerification(store.authRepository),
        deleteAccount: DeleteAccount(store.authRepository),
        signInWithGoogle: SignInWithGoogle(store.authRepository),
        signInWithApple: SignInWithApple(store.authRepository),
        signInWithGitHub: SignInWithGitHub(store.authRepository),
        completeSocialSignUp: CompleteSocialSignUp(store.authRepository),
      ),
      gigsViewModel: GigsViewModel(store.gigRepository),
      applicationsViewModel: ApplicationsViewModel(store),
      messagesViewModel: MessagesViewModel(store),
      child: MaterialApp(theme: Pal.theme, home: const MyProfilePage()),
    );

void main() {
  testWidgets('profile header stays clean and zero counts are hidden',
      (tester) async {
    tester.view.physicalSize = const Size(390, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = TalaashStore()
      ..name = 'Ali Raza'
      ..skills = 'Flutter, AI'
      ..semester = 5;
    await tester.pumpWidget(_app(store));
    await tester.pump();

    // Clean header: identity + Edit, no count crowd.
    expect(find.text('Ali Raza'), findsOneWidget);
    expect(find.text('Edit profile'), findsOneWidget);
    for (final label in [
      'Connections',
      'Followers',
      'Following',
      'Profile views',
      'Your activity at a glance',
    ]) {
      expect(find.text(label), findsNothing, reason: '$label at zero');
    }
    expect(find.text('0'), findsNothing);

    // Once a count is real, it appears in its own stats row below.
    store.myFollowers = 3;
    store.refresh();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Your activity at a glance'), findsOneWidget);
    expect(find.text('Followers'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Connections'), findsNothing);
    expect(find.text('Profile views'), findsNothing);
  });
}
