import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/config/access_config.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../data/repositories/auth_repository_impl.dart';
import '../../../shared/widgets/pieces.dart';

/// Splash + auth gate.
///
/// Waits for the FIRST real auth-state emission (no fixed-timer race
/// against Firebase session restore), reloads the account to read the
/// true emailVerified state, then routes:
///  - unverified password account -> email verification only
///  - signed-in verified user -> their home
///  - everyone else -> onboarding (first launch) or Welcome
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  final List<Timer> _timers = [];

  /// Non-null when the restored session was banned: the account has
  /// already been signed out and this reason ('' = none recorded)
  /// is shown instead of entering the app.
  String? _bannedReason;

  Future<void> _wait(Duration duration) {
    final completer = Completer<void>();
    _timers.add(
      Timer(duration, () {
        if (!completer.isCompleted) completer.complete();
      }),
    );
    return completer.future;
  }

  @override
  void dispose() {
    for (final timer in _timers) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _decide());
  }

  Future<void> _decide() async {
    final s = TalaashScope.of(context);
    final repo = s.authRepository;
    // Minimum brand moment, in parallel with the auth wait — the
    // decision below never happens before the first auth emission.
    final minDelay = _wait(const Duration(milliseconds: 900));
    String? uid;
    try {
      uid = await repo.authStateChanges().first.timeout(
        const Duration(seconds: 4),
        onTimeout: () => repo.currentUid,
      );
    } catch (_) {
      uid = repo.currentUid;
    }
    var needsVerification = false;
    if (uid != null) {
      // Banned accounts are signed out here and never routed inside.
      String? banned;
      try {
        banned = await repo.bannedReason();
      } catch (_) {
        banned = null;
      }
      if (banned != null) {
        await minDelay;
        if (mounted) setState(() => _bannedReason = banned);
        return;
      }
      try {
        needsVerification = await repo.needsEmailVerification();
      } catch (_) {
        needsVerification = false;
      }
      // Give the profile document a brief chance to land so the role
      // (student / client / admin) routes to the right home.
      var waited = 0;
      while (mounted && s.loading && waited < 2000) {
        await _wait(const Duration(milliseconds: 100));
        waited += 100;
      }
    }
    await minDelay;
    if (!mounted) return;
    if (uid != null && needsVerification) {
      Nav.replace(context, 'email_verification');
    } else if (uid != null) {
      Nav.replace(
        context,
        s.role == 'client'
            ? 'client_home'
            : s.role == 'admin'
            ? 'admin_dashboard'
            : 'student_home',
      );
    } else if (!s.onboardingSeen) {
      Nav.replace(context, 'onboarding');
    } else {
      Nav.replace(context, 'welcome');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_bannedReason != null) {
      return TPage(
        title: 'Account suspended',
        subtitle: 'This account cannot use Talaash.',
        tag: 'TALAASH / SUSPENDED',
        nav: false,
        children: [
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.block_outlined, size: 36),
                const SizedBox(height: 12),
                secondary(AccessConfig.bannedError),
                if (_bannedReason!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  secondary('Reason: $_bannedReason'),
                ],
              ],
            ),
          ),
          TButton(
            'Back to sign in',
            icon: Icons.login_outlined,
            onTap: () => Nav.replace(context, 'welcome'),
          ),
        ],
      );
    }
    return TPage(
      title: 'Find your next opportunity.',
      subtitle: 'A better start for emerging talent.',
      tag: 'TALAASH / WELCOME',
      nav: false,
      children: [
        const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 26),
            child: TalaashLogo(size: 104),
          ),
        ),
        HeroBanner(
          heading: 'Your skills deserve to be discovered.',
          caption:
              'A student-first community for sharing work, finding projects and building connections.',
          cta: 'Get started',
          onTap: () => Nav.go(context, 'welcome'),
        ),
        const Center(
          child: Padding(
            padding: EdgeInsets.only(top: 18),
            child: CircularProgressIndicator(),
          ),
        ),
      ],
    );
  }
}
