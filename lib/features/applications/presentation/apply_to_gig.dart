import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

/// One-click apply: your profile IS your CV. The student sees the
/// exact CV that will be sent, may add a short note, and taps once.
/// A second application to the same gig/project is blocked.
class ApplyToGigPage extends StatefulWidget {
  const ApplyToGigPage({super.key});
  @override
  State<ApplyToGigPage> createState() => _ApplyToGigPageState();
}

class _ApplyToGigPageState extends State<ApplyToGigPage> {
  final controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final forProject = s.applyProjectMode;
    final g = s.gig(s.activeGigId);
    final p = s.project(s.activeProjectId);
    if (forProject && p == null) {
      return const TPage(title: 'Project not found', children: []);
    }
    if (!forProject && g == null) {
      return const TPage(title: 'Gig not found', children: []);
    }
    final title = forProject ? p!.title : g!.title;
    final pkg = forProject
        ? null
        : g!.packages.where((x) => x.name == s.selectedGigPackage).firstOrNull;
    final alreadyApplied = forProject
        ? s.hasAppliedToProject(p!)
        : s.hasAppliedToGig(g!);
    return TPage(
      title: 'Apply to $title',
      subtitle: 'Your profile is your CV — one tap sends it.',
      tag: 'APPLICATION / NEW',
      children: [
        if (pkg != null)
          TCard(
            child: secondary(
              'Package: ${pkg.name} · PKR ${pkg.price} · ${pkg.deliveryDays} days delivery',
            ),
          ),
        TCard(
          color: Pal.lilac,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tTitle('Your profile CV', size: 19),
              const SizedBox(height: 10),
              secondary(s.myCvText()),
              const SizedBox(height: 12),
              TButton(
                'Edit profile CV',
                outline: true,
                icon: Icons.edit_outlined,
                onTap: () => Nav.go(context, 'edit_profile'),
              ),
            ],
          ),
        ),
        if (alreadyApplied)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tTitle('Already applied', size: 18),
                const SizedBox(height: 8),
                secondary(
                  'You already applied to this ${forProject ? 'project' : 'gig'}. '
                  'One application per opportunity — track it in My Applications.',
                ),
                const SizedBox(height: 12),
                TButton(
                  'My applications',
                  icon: Icons.assignment_outlined,
                  onTap: () => Nav.replace(context, 'my_applications'),
                ),
              ],
            ),
          )
        else ...[
          TCard(
            child: Column(
              children: [
                TInput(
                  'Short note (optional)',
                  controller: controller,
                  maxLines: 3,
                  maxLength: 500,
                  hint: 'Why are you a good fit? (optional)',
                ),
                SizedBox(
                  width: double.infinity,
                  child: TButton(
                    _sending ? 'Sending...' : 'Apply with my profile CV',
                    icon: Icons.send_outlined,
                    onTap: () async {
                      if (_sending) return;
                      setState(() => _sending = true);
                      final message = s.myCvText(note: controller.text.trim());
                      final ok = forProject
                          ? await s.apply(p!, message)
                          : await s.applyToGig(g!, message, package: pkg);
                      if (!context.mounted) return;
                      setState(() => _sending = false);
                      if (ok) {
                        toast(context, 'Application submitted');
                        Nav.replace(context, 'my_applications');
                      } else {
                        toast(
                          context,
                          s.lastWriteError ??
                              'Application could not be submitted. You may have already applied.',
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          TCard(
            color: Pal.lilac,
            child: secondary(
              'Your CV snapshot is sent to the owner and saved in My Applications. '
              'Payment stays in escrow until work is accepted and completed.',
            ),
          ),
        ],
      ],
    );
  }
}
