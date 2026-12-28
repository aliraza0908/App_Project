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
import 'package:talaash_app/features/interviews/domain/interview.dart';
import 'package:talaash_app/features/interviews/presentation/interview_detail.dart';
import 'package:talaash_app/features/interviews/presentation/interview_history.dart';
import 'package:talaash_app/features/messages/presentation/messages_view_model.dart';

Widget _app(TalaashStore store, Widget child) => TalaashScope(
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
);

void main() {
  testWidgets('interview detail shows participants, time, and status', (
    tester,
  ) async {
    final store = TalaashStore();
    addTearDown(store.dispose);
    final interview = Interview(
      id: 'interview-1',
      companyId: 'company-1',
      companyName: 'Talaash Labs',
      studentId: 'student-1',
      studentName: 'A Student',
      scheduledAt: DateTime(2027, 4, 12, 9),
      status: InterviewStatus.accepted,
    );

    await tester.pumpWidget(_app(store, InterviewDetailPage(interview: interview)));
    await tester.pumpAndSettle();

    expect(find.text('Talaash Labs'), findsOneWidget);
    expect(find.textContaining('April 12, 2027'), findsOneWidget);
    expect(find.textContaining('60 minutes'), findsOneWidget);
    expect(find.text('Accepted'), findsOneWidget);
  });

  testWidgets('interview history explains when sign-in is required', (
    tester,
  ) async {
    final store = TalaashStore();
    addTearDown(store.dispose);

    await tester.pumpWidget(_app(store, const InterviewHistoryPage()));
    await tester.pumpAndSettle();

    expect(find.text('Interview history'), findsOneWidget);
    expect(find.text('Sign in required'), findsOneWidget);
    expect(find.text('Sign in to see interview history.'), findsOneWidget);
  });
}
