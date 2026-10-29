import 'package:flutter/material.dart';

import '../screens/home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/signup_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/trust_tier_screen.dart';

/// Screens ke naam (routes) ek jagah par.
/// Use: Navigator.pushNamed(context, AppRoutes.login);
///
/// Note: Job Detail screen ko job chahiye hoti hai, isliye usko
/// MaterialPageRoute se open karte hain (home_screen.dart dekhein).
class AppRoutes {
  AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String trustTier = '/trust-tier';

  static Map<String, WidgetBuilder> get routes => {
        splash: (_) => const SplashScreen(),
        onboarding: (_) => const OnboardingScreen(),
        login: (_) => const LoginScreen(),
        signup: (_) => const SignupScreen(),
        home: (_) => const HomeScreen(),
        profile: (_) => const ProfileScreen(),
        trustTier: (_) => const TrustTierScreen(),
      };
}
