import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

/// Role select: tapping a role smoothly fills it with a teal tint
/// (student navy / client teal accent), lifts it, and
/// the Continue button changes with the selection.
class RoleSelectionPage extends StatefulWidget {
  const RoleSelectionPage({super.key});
  @override
  State<RoleSelectionPage> createState() => _RoleSelectionPageState();
}

class _RoleSelectionPageState extends State<RoleSelectionPage> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    _selected ??= (s.role == 'client' || s.role == 'student') ? s.role : null;
    return TPage(
      title: 'How will you use Talaash?',
      subtitle:
          'Pick a path to create your account. Your role is set at sign-up.',
      tag: 'ACCOUNT / ROLE',
      nav: false,
      children: [
        _roleCard(
          value: 'student',
          title: 'Join as a student',
          text: 'Showcase skills and find projects',
          icon: Icons.school_outlined,
          accent: Pal.purple,
        ),
        _roleCard(
          value: 'client',
          title: 'Hire talent',
          text: 'Hire emerging talent for your ideas',
          icon: Icons.business_center_outlined,
          accent: Pal.tealDeep,
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, .18),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: SizedBox(
            key: ValueKey(_selected),
            width: double.infinity,
            child: TButton(
              _selected == 'client'
                  ? 'Continue as client'
                  : 'Continue as student',
              icon: Icons.arrow_outward_rounded,
              color: _selected == 'client' ? Pal.tealDeep : Pal.purple,
              onTap: () {
                s.setRole(_selected ?? 'student');
                Nav.go(context, 'sign_up');
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _roleCard({
    required String value,
    required String title,
    required String text,
    required IconData icon,
    required Color accent,
  }) {
    final selected = _selected == value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AnimatedScale(
        scale: selected ? 1.015 : 1,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, selected ? -3 : 0, 0),
          decoration: BoxDecoration(
            color: selected ? context.lilacColor : context.surfaceColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected ? Pal.olive : context.lineColor,
              width: selected ? 1.6 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: selected ? .38 : .07),
                blurRadius: selected ? 26 : 14,
                offset: Offset(0, selected ? 12 : 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => setState(() => _selected = value),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: selected
                            ? Pal.olive.withValues(alpha: .22)
                            : accent.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Icon(
                        icon,
                        size: 28,
                        color: selected ? Pal.tealDeep : accent,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 240),
                            style: TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: context.inkColor,
                            ),
                            child: Text(title),
                          ),
                          const SizedBox(height: 4),
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 240),
                            style: TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 14,
                              height: 1.4,
                              color: context.mutedColor,
                            ),
                            child: Text(text),
                          ),
                        ],
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: selected
                          ? const Icon(
                              Icons.check_circle_rounded,
                              key: ValueKey('on'),
                              color: Pal.olive,
                              size: 26,
                            )
                          : Icon(
                              Icons.arrow_forward_ios,
                              key: const ValueKey('off'),
                              size: 17,
                              color: context.mutedColor,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
