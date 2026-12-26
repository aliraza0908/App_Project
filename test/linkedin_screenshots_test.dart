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
import 'package:talaash_app/features/student/presentation/student_home.dart';
import 'package:talaash_app/shared/models/app_entities.dart';

/// Responsive verification screenshots (390 mobile / 1440 desktop)
/// for the LinkedIn profile + home. Run with --update-goldens to
/// regenerate test/goldens/*.png; layout overflow fails the test.
void main() {
  Future<void> pump(WidgetTester tester, Widget child, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = TalaashStore()
      ..signedIn = true
      ..name = 'Muhammad Ali Raza'
      ..headline = 'AI/ML Developer · Manager at Micro X'
      ..university = 'COMSATS University Sahiwal'
      ..city = 'Sahiwal'
      ..about =
          'I build AI products for businesses — chatbots, automations '
          'and ML systems that save real hours every week.'
      ..skills = 'Flutter, AI/ML, n8n'
      ..username = 'ali-raza'
      ..openToWork = true
      ..openTo = ['Internships', 'Freelance gigs'];
    store.members.addAll([
      TMember(
        1,
        'Sara Khan',
        'Flutter · UI',
        5,
        0,
        uid: 'u-sara',
        headline: 'Flutter developer',
        university: 'COMSATS University Sahiwal',
        connected: true,
        connectionState: 'connected',
      ),
      TMember(
        2,
        'Ahmed Raza',
        'AI · Python',
        6,
        0,
        uid: 'u-ahmed',
        headline: 'ML engineer',
        university: 'COMSATS University Sahiwal',
      ),
    ]);
    store.posts.addAll([
      TPost(
        1,
        'Sara Khan',
        'Shipped our final-year project demo today. Grateful for the team!',
        kind: 'Update',
        ownerId: 'u-sara',
        likes: 12,
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      TPost(
        2,
        'Ahmed Raza',
        'Which stack would you pick for a student marketplace?',
        kind: 'Poll',
        ownerId: 'u-ahmed',
        pollOptions: ['Flutter', 'React Native', 'Native'],
        pollVotes: {'u-sara': 0},
        createdAt: DateTime.now().subtract(const Duration(hours: 5)),
      ),
    ]);
    addTearDown(store.dispose);
    await tester.pumpWidget(
      TalaashScope(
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
        child: MaterialApp(theme: Pal.theme, home: child),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('profile 390', (tester) async {
    await pump(tester, const MyProfilePage(), const Size(390, 844));
    await expectLater(
      find.byType(MyProfilePage),
      matchesGoldenFile('goldens/profile_390.png'),
    );
  });

  testWidgets('profile 1440', (tester) async {
    await pump(tester, const MyProfilePage(), const Size(1440, 1000));
    await expectLater(
      find.byType(MyProfilePage),
      matchesGoldenFile('goldens/profile_1440.png'),
    );
  });

  testWidgets('home 390', (tester) async {
    await pump(tester, const StudentHomePage(), const Size(390, 844));
    await expectLater(
      find.byType(StudentHomePage),
      matchesGoldenFile('goldens/home_390.png'),
    );
  });

  testWidgets('home 1440', (tester) async {
    await pump(tester, const StudentHomePage(), const Size(1440, 1000));
    await expectLater(
      find.byType(StudentHomePage),
      matchesGoldenFile('goldens/home_1440.png'),
    );
  });
}
