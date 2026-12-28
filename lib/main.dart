import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'core/error_reporting.dart';
import 'core/deep_link.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'data/store.dart';
import 'features/applications/presentation/applications_view_model.dart';
import 'features/auth/domain/usecases/account_actions.dart';
import 'features/auth/domain/usecases/sign_in.dart';
import 'features/auth/domain/usecases/sign_up.dart';
import 'features/auth/domain/usecases/social_sign_in.dart';
import 'features/auth/presentation/auth_view_model.dart';
import 'features/calls/presentation/incoming_call.dart';
import 'features/gigs/presentation/gigs_view_model.dart';
import 'features/messages/presentation/messages_view_model.dart';
import 'features/notifications/data/push_notification_service.dart';
import 'firebase_options.dart';

final talaashNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  // Initializes app-wide services before showing the widget tree; skipping
  // this ordering can leave Firebase-backed features and notifications unready.
  // Global error monitoring: framework errors, platform errors and
  // uncaught async errors are all reported (see error_reporting.dart;
  // Crashlytics does not support Flutter Web).
  ErrorReporting.install();
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    try {
      final app = await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      debugPrint('Firebase connected: ${app.options.projectId}');
    } catch (e, st) {
      ErrorReporting.report(e, st, context: 'firebase_init', fatal: true);
    }

    // Hydrates shared app state before first render; skipping this load can
    // briefly show empty or stale account and feature data.
    final store = TalaashStore();
    await store.loadSnapshot();
    await PushNotificationService.instance.initialize(talaashNavigatorKey);
    runApp(TalaashApp(store: store));
  }, (error, stack) {
    ErrorReporting.report(error, stack, context: 'zone', fatal: true);
  });
}

/// Composition root: builds the object graph by hand (dependency
/// injection without a framework). Repositories -> use cases ->
/// ViewModels -> views, exposed through [TalaashScope].
class TalaashApp extends StatefulWidget {
  const TalaashApp({super.key, this.store});
  final TalaashStore? store;
  @override
  State<TalaashApp> createState() => _TalaashAppState();
}

class _TalaashAppState extends State<TalaashApp> {
  late final TalaashStore store = widget.store ?? TalaashStore();
  // Creates feature view models around the same store; mismatched wiring can
  // make screens read and update disconnected state.
  late final AuthViewModel authViewModel = AuthViewModel(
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
  );
  late final GigsViewModel gigsViewModel = GigsViewModel(store.gigRepository);
  late final ApplicationsViewModel applicationsViewModel =
      ApplicationsViewModel(store);
  late final MessagesViewModel messagesViewModel = MessagesViewModel(store);

  @override
  void dispose() {
    // Releases listeners and store resources when the app scope is removed;
    // omitting cleanup can leave stale listeners reacting to later updates.
    authViewModel.dispose();
    gigsViewModel.dispose();
    applicationsViewModel.dispose();
    messagesViewModel.dispose();
    store.dispose();
    super.dispose();
  }

  @override
  // Exposes shared dependencies and app navigation/theme; without this scope,
  // descendant screens cannot resolve their state or route correctly.
  Widget build(BuildContext context) => TalaashScope(
        store: store,
        authViewModel: authViewModel,
        gigsViewModel: gigsViewModel,
        applicationsViewModel: applicationsViewModel,
        messagesViewModel: messagesViewModel,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => MaterialApp(
            title: 'Talaash | Your next opportunity',
            debugShowCheckedModeBanner: false,
            theme: Pal.theme,
            darkTheme: Pal.darkTheme,
            themeMode: store.themeMode,
            navigatorKey: talaashNavigatorKey,
            // A platform deep link becomes the initial route; splash
            // remains the default. PendingDeepLink preserves the
            // target across sign-in (see SplashPage).
            onGenerateInitialRoutes: (initialRoute) {
              final link = parseTalaashDeepLink(initialRoute);
              if (link != null) {
                PendingDeepLink.save(link);
              }
              return [
                MaterialPageRoute<dynamic>(
                  settings: const RouteSettings(name: '/splash'),
                  builder: Nav.routes['/splash']!,
                ),
              ];
            },
            onGenerateRoute: Nav.onGenerateRoute,
            routes: Nav.routes,
            builder: (context, child) => IncomingCallListener(
              store: store,
              navigatorKey: talaashNavigatorKey,
              child: child!,
            ),
          ),
        ),
      );
}
