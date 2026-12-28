import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class ClientHomePage extends StatelessWidget {
  const ClientHomePage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final mine = s.projects.where((p) => p.ownerId == s.uid).toList();
    // Only applications RECEIVED on my projects — never my own
    // applications to other people's work.
    final received = s.applications
        .where((a) => a.ownerId == s.uid && a.applicantId != s.uid)
        .length;
    return TPage(
      title: 'Create something great.',
      subtitle: 'Find the right emerging talent for your next idea.',
      tag: 'CLIENT / DASHBOARD',
      children: [
        HeroBanner(
          heading: 'Your idea. Their talent.',
          caption:
              'Post a project and discover qualified students within your budget.',
          cta: 'Post a project',
          onTap: () => Nav.go(context, 'post_project'),
        ),
        Row(
          children: [
            StatTile('${mine.length}', 'Projects', icon: Icons.work_outline),
            const SizedBox(width: 8),
            StatTile(
              '$received',
              'Applications received',
              icon: Icons.assignment_outlined,
            ),
          ],
        ),
        sectionHeader(
          'Recent projects',
          'Manage',
          () => Nav.go(context, 'my_projects'),
        ),
        for (final p in mine.take(2)) projectTile(context, p),
        if (mine.isEmpty)
          EmptyState(
            icon: Icons.work_outline,
            title: 'No projects yet',
            message: 'Post your first brief to attract student talent.',
            ctaLabel: 'Post a project',
            onCta: () => Nav.go(context, 'post_project'),
          ),
        TButton(
          'My company page',
          outline: true,
          icon: Icons.business_outlined,
          onTap: () {
            s.activeMemberId = null;
            Nav.go(context, 'company_page');
          },
        ),
        space,
        TButton(
          'Schedule an interview',
          outline: true,
          icon: Icons.event_available_outlined,
          onTap: () => Nav.go(context, 'company_interviews'),
        ),
        space,
        TButton(
          'Discover talent',
          outline: true,
          icon: Icons.people_outline,
          onTap: () => Nav.go(context, 'talent_search'),
        ),
      ],
    );
  }
}
