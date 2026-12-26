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
  testWidgets('LinkedIn header shows real counts, dashboard is private',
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

    // LinkedIn-style header: real connection/follower counts show
    // even at zero, and the private dashboard carries the zeros.
    expect(find.text('Ali Raza'), findsOneWidget);
    expect(find.text('Edit profile'), findsOneWidget);
    expect(find.text('0 connections'), findsOneWidget);
    expect(find.text('0 followers'), findsWidgets);
    await tester.scrollUntilVisible(find.text('Your dashboard'), 300);
    expect(find.text('Your dashboard'), findsOneWidget);
    expect(find.text('Private to you'), findsOneWidget);
    expect(find.text('Your activity at a glance'), findsNothing);

    // Once a count is real, the header and dashboard move with it.
    store.myFollowers = 3;
    store.myProfileViews = 7;
    store.refresh();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('3 followers'), findsWidgets);
    expect(find.text('Profile views'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
  });
}
