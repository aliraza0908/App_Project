import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/app_colors.dart';
import '../core/app_routes.dart';
import '../widgets/primary_button.dart';

/// SCREEN 2: Onboarding (3 pages)
/// App ke 3 main pillars samjhata hai:
///  1) Marketplace  2) Trust tiers  3) Safe payments
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _floatController;
  int _currentPage = 0;

  // Teeno pages ka content
  static const List<_PageData> _pages = [
    _PageData(
      title: 'Find Work That Fits Your Skills',
      subtitle:
          'Gigs, fresher jobs and startup teams made for students, all in one place.',
      urdu: 'اپنی مہارت کے مطابق کام تلاش کریں',
      icon: Icons.travel_explore_rounded,
      chips: [
        _FloatChip('Logo Design', Icons.brush_rounded, Color(0xFFE8618C),
            Alignment(-1, -0.75)),
        _FloatChip('94% match', Icons.auto_awesome_rounded, AppColors.accent,
            Alignment(1, -0.15)),
        _FloatChip('Flutter App', Icons.phone_android_rounded, AppColors.blue,
            Alignment(-0.85, 0.8)),
      ],
    ),
    _PageData(
      title: 'Trust That You Earn',
      subtitle:
          'Sign up with your university email and grow from New User to Verified Pro.',
      urdu: 'بھروسہ جو آپ خود کماتے ہیں',
      icon: Icons.verified_user_rounded,
      chips: [
        _FloatChip('Blue Tick', Icons.verified_rounded, AppColors.blue,
            Alignment(-1, -0.7)),
        _FloatChip('Gold Tag', Icons.workspace_premium_rounded, AppColors.gold,
            Alignment(1, -0.1)),
        _FloatChip('.edu.pk verified', Icons.school_rounded, AppColors.primary,
            Alignment(-0.7, 0.85)),
      ],
    ),
    _PageData(
      title: 'Get Paid Safely',
      subtitle:
          'Milestone escrow with JazzCash and Easypaisa protects you and your client.',
      urdu: 'محفوظ ادائیگی، بغیر کسی ڈر کے',
      icon: Icons.account_balance_wallet_rounded,
      chips: [
        _FloatChip('30% booking', Icons.lock_rounded, AppColors.primary,
            Alignment(-1, -0.7)),
        _FloatChip('JazzCash', Icons.payments_rounded, Color(0xFFE8452C),
            Alignment(1, -0.1)),
        _FloatChip('Easypaisa', Icons.payments_rounded, Color(0xFF1FA971),
            Alignment(-0.8, 0.85)),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    // Floating chips upar neeche halke se hilte rahenge
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  void _goToLogin() {
    Navigator.pushReplacementNamed(context, AppRoutes.login);
  }

  void _next() {
    if (_currentPage == _pages.length - 1) {
      _goToLogin();
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isLast = _currentPage == _pages.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ---- Top bar: logo name + Skip ----
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
              child: Row(
                children: [
                  const Icon(Icons.travel_explore_rounded,
                      color: AppColors.primary),
                  const SizedBox(width: 8),
                  const Text(
                    'Talaash',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const Spacer(),
                  AnimatedOpacity(
                    opacity: isLast ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: TextButton(
                      onPressed: isLast ? null : _goToLogin,
                      child: const Text(
                        'Skip',
                        style: TextStyle(
                          color: AppColors.textGrey,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ---- Pages ----
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) => _OnboardingPage(
                  data: _pages[index],
                  floatAnimation: _floatController,
                ),
              ),
            ),

            // ---- Dots + Button ----
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (i) {
                      final bool active = i == _currentPage;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 28 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active ? AppColors.primary : AppColors.border,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    text: isLast ? 'Get Started' : 'Next',
                    icon: isLast
                        ? Icons.rocket_launch_rounded
                        : Icons.arrow_forward_rounded,
                    onPressed: _next,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Data classes
// ---------------------------------------------------------------------------

class _PageData {
  final String title;
  final String subtitle;
  final String urdu;
  final IconData icon;
  final List<_FloatChip> chips;

  const _PageData({
    required this.title,
    required this.subtitle,
    required this.urdu,
    required this.icon,
    required this.chips,
  });
}

class _FloatChip {
  final String text;
  final IconData icon;
  final Color color;
  final Alignment alignment;

  const _FloatChip(this.text, this.icon, this.color, this.alignment);
}

// ---------------------------------------------------------------------------
// Ek page ka UI
// ---------------------------------------------------------------------------

class _OnboardingPage extends StatelessWidget {
  final _PageData data;
  final Animation<double> floatAnimation;

  const _OnboardingPage({required this.data, required this.floatAnimation});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 16),

          // ---- Illustration ----
          SizedBox(
            height: 300,
            width: double.infinity,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Bada halka circle
                Container(
                  width: 270,
                  height: 270,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [AppColors.mintSoft, AppColors.background],
                    ),
                  ),
                ),
                // Beech ka main icon
                Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    gradient: AppColors.mainGradient,
                    borderRadius: BorderRadius.circular(46),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 30,
                        offset: const Offset(0, 16),
                      ),
                    ],
                  ),
                  child: Icon(data.icon, size: 76, color: Colors.white),
                ),
                // Floating chips
                for (int i = 0; i < data.chips.length; i++)
                  Align(
                    alignment: data.chips[i].alignment,
                    child: AnimatedBuilder(
                      animation: floatAnimation,
                      builder: (context, child) {
                        // Chips ek upar, ek neeche (alternate)
                        final double direction = i.isEven ? 1 : -1;
                        final double dy =
                            (floatAnimation.value - 0.5) * 14 * direction;
                        return Transform.translate(
                          offset: Offset(0, dy),
                          child: child,
                        );
                      },
                      child: _ChipCard(chip: data.chips[i]),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // ---- Text ----
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            data.subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14.5,
              color: AppColors.textGrey,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          // Urdu line (app bilingual hai)
          Text(
            data.urdu,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: GoogleFonts.notoNastaliqUrdu(
              fontSize: 15,
              height: 1.9,
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

/// Floating chhota white card (icon + text).
class _ChipCard extends StatelessWidget {
  final _FloatChip chip;

  const _ChipCard({required this.chip});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(chip.icon, size: 18, color: chip.color),
          const SizedBox(width: 6),
          Text(
            chip.text,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
