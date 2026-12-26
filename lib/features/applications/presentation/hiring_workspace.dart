import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class HiringWorkspacePage extends StatelessWidget {
  const HiringWorkspacePage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final received = s.applications
        .where((a) => a.ownerId == s.uid && a.applicantId != s.uid)
        .toList();
    final shortlisted = s.members.where((m) => m.shortlisted).length;
    return TPage(
      title: 'Hiring workspace',
      subtitle: 'Turn applications into your next collaboration.',
      tag: 'CLIENT / HIRING',
      children: [
        Row(
          children: [
            StatTile(
              '${received.length}',
              'Applications received',
              icon: Icons.assignment_outlined,
            ),
            const SizedBox(width: 8),
            StatTile(
              '$shortlisted',
              'Shortlisted',
              icon: Icons.bookmark_outline,
            ),
          ],
        ),
        if (received.isNotEmpty) sectionHeader('Active applications'),
        for (final a in received)
          TCard(
            child: ListTile(
              title: Text(
                a.targetTitle.isNotEmpty ? a.targetTitle : 'Application',
              ),
              subtitle: Text(
                '${a.applicantName.isNotEmpty ? '${a.applicantName} · ' : ''}Status: ${a.status}',
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == a.status) return;
                  if (v == 'Rejected' || v == 'Completed') {
                    final ok = await confirmAction(
                      context,
                      title: 'Mark as $v?',
                      message:
                          'This application will be marked $v. The applicant will be notified.',
                      confirmLabel: 'Mark $v',
                      destructive: v == 'Rejected',
                    );
                    if (!ok || !context.mounted) return;
                  }
                  s.updateApplication(a, v);
                  if (context.mounted) {
                    toast(context, 'Application marked $v');
                  }
                },
                itemBuilder: (_) => [
                  for (final v in [
                    'Pending',
                    'Shortlisted',
                    'Accepted',
                    'Completed',
                    'Rejected',
                  ])
                    PopupMenuItem(value: v, child: Text(v)),
                ],
              ),
            ),
          ),
        if (received.isEmpty)
          EmptyState(
            icon: Icons.inbox_outlined,
            title: 'No applications yet',
            message:
                'Post a project and student applications will appear here.',
            ctaLabel: 'Post a project',
            onCta: () => Nav.go(context, 'post_project'),
          ),
        TButton(
          'Review all applications',
          onTap: () => Nav.go(context, 'applications_received'),
        ),
      ],
    );
  }
}
