import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../shared/widgets/hero_rings.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

/// Landing hero matched to talaash.microx.tech: eyebrow pill, plum
/// headline with a serif-italic lavender accent, the floating 3D
/// rings, Join / Hire actions, trust row and the three steps.
class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return TPage(title: 'Welcome', tag: 'TALAASH', nav: false, hero: false, children: [
      Container(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
        decoration: BoxDecoration(
          color: context.isDark ? Pal.darkCard : const Color(0xFFFDFBF7),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: context.lineColor),
          boxShadow: Pal.softShadow(context.isDark),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: Pal.olive.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Pal.olive.withValues(alpha: .4)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 7, height: 7, decoration: const BoxDecoration(color: Pal.olive, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              const Text('YOUR NEXT CHAPTER STARTS HERE',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.8, color: Pal.tealDeep)),
            ]),
          ),
          const SizedBox(height: 18),
          RichText(
            text: TextSpan(
              style: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 42,
                fontWeight: FontWeight.w700,
                height: 1.02,
                letterSpacing: -1.6,
                color: context.inkColor,
              ),
              children: const [
                TextSpan(text: 'Your talent deserves '),
                TextSpan(
                  text: 'a real beginning.',
                  style: TextStyle(
                    fontFamily: Pal.serif,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w400,
                    color: Pal.plumSoft,
                    letterSpacing: -.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          secondary(
              "Meet your people, share your work and turn what you know into what comes next. A professional home for Pakistan's students and fresh graduates."),
          Center(child: HeroRings(size: 250, labels: true)),
          Row(children: [
            Expanded(child: TButton('Join as Student', icon: Icons.arrow_outward_rounded, onTap: () { TalaashScope.of(context).setRole('student'); Nav.go(context, 'role_selection'); })),
            const SizedBox(width: 10),
            Expanded(child: TButton('Hire Talent', outline: true, onTap: () { TalaashScope.of(context).setRole('client'); Nav.go(context, 'role_selection'); })),
          ]),
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Wrap(spacing: 18, runSpacing: 8, children: [
            _trust(Icons.verified_outlined, 'Verified identities'),
            _trust(Icons.school_outlined, 'Built for students'),
            _trust(Icons.auto_awesome_outlined, 'AI growth guidance'),
          ]),
          const SizedBox(height: 18),
        ]),
      ),
      const SizedBox(height: 6),
      Center(
        child: TextButton(
          onPressed: () => Nav.go(context, 'sign_in'),
          child: const Text('Already have an account? Sign in'),
        ),
      ),
      sectionHeader('A little more possible, every day'),
      _step('01', 'Build your profile',
          'Show the skills, projects and point of view that make your work yours.'),
      _step('02', 'Get discovered',
          'Find people looking for exactly your curiosity, craft and perspective.'),
      _step('03', 'Earn your next win',
          'Turn your growing confidence into meaningful gigs and paid work.'),
      const TeamSection(),
    ]);
  }

  Widget _trust(IconData icon, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 17, color: Pal.olive),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Pal.muted)),
      ]);

  Widget _step(String number, String title, String text) => TCard(
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(number,
              style: const TextStyle(
                  fontFamily: Pal.serif,
                  fontStyle: FontStyle.italic,
                  fontSize: 26,
                  color: Pal.plumSoft)),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            tTitle(title, size: 18),
            const SizedBox(height: 5),
            secondary(text),
          ])),
        ]),
      );
}
