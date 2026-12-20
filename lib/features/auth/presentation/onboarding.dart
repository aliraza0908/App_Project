import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../data/repositories/auth_repository_impl.dart';
import '../../../shared/widgets/pieces.dart';

/// First-launch onboarding: 3 swipeable screens, Skip/Next, shown once
/// (persisted via TalaashStore.onboardingSeen).
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  int _page = 0;

  static const _slides = [
    (
      Icons.school_outlined,
      'Your skills deserve to be discovered',
      'Talaash is a student-first marketplace. Showcase your portfolio, skills and semester projects.',
    ),
    (
      Icons.work_outline_rounded,
      'Find gigs and real projects',
      'Browse gigs from other students and projects from clients. Apply with a proposal in minutes.',
    ),
    (
      Icons.chat_bubble_outline_rounded,
      'Chat, agree, get paid safely',
      'Message directly, agree the scope, and track payment from funded to released — all in one place.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final s = TalaashScope.of(context);
    s.markOnboardingSeen();
    // An unverified password account stops at verification, even here.
    var needsVerification = false;
    try {
      needsVerification = await s.authRepository.needsEmailVerification();
    } catch (_) {}
    if (!mounted) return;
    if (needsVerification) {
      Nav.replace(context, 'email_verification');
    } else if (s.signedIn) {
      Nav.replace(
        context,
        s.role == 'client'
            ? 'client_home'
            : s.role == 'admin'
            ? 'admin_dashboard'
            : 'student_home',
      );
    } else {
      Nav.replace(context, 'welcome');
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'talaash',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.6,
                    ),
                  ),
                  TextButton(onPressed: _finish, child: const Text('Skip')),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (context, i) {
                    final (icon, title, body) = _slides[i];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 132,
                          height: 132,
                          decoration: BoxDecoration(
                            color: context.lilacColor,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon, size: 62, color: Pal.purple),
                        ),
                        const SizedBox(height: 34),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          body,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: context.mutedColor,
                            height: 1.55,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _page ? 26 : 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: i == _page ? Pal.purple : context.lineColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 26),
              SizedBox(
                width: double.infinity,
                child: TButton(
                  last ? 'Get started' : 'Next',
                  icon: last
                      ? Icons.rocket_launch_outlined
                      : Icons.arrow_forward_rounded,
                  onTap: () {
                    if (last) {
                      _finish();
                    } else {
                      _controller.nextPage(
                        duration: const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
