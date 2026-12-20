import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class MyProjectsPage extends StatelessWidget {
  const MyProjectsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    if (s.role == 'student') {
      final matches = s.projects
          .where(
            (p) =>
                p.status == 'Open' &&
                (s.category == 'All' || p.category == s.category),
          )
          .toList();
      return TPage(
        title: 'Find your next opportunity',
        subtitle: 'Client project briefs open for student applications.',
        tag: 'STUDENT / PROJECTS',
        children: [
          HeroBanner(
            heading: 'A small beginning. Real possibilities.',
            caption: 'Explore projects that value emerging talent.',
            cta: 'My applications',
            onTap: () => Nav.go(context, 'my_applications'),
          ),
          categoryChips(context),
          space,
          sectionHeader('${matches.length} open projects'),
          for (final p in matches) projectTile(context, p),
          if (matches.isEmpty)
            EmptyState(
              icon: Icons.work_outline,
              title: s.projects.isEmpty
                  ? 'No open projects yet'
                  : 'No projects in this category',
              message: s.projects.isEmpty
                  ? 'When clients post project briefs, they will appear here.'
                  : 'Try another category to see more briefs.',
              ctaLabel: s.category == 'All' ? null : 'Show all categories',
              onCta: s.category == 'All'
                  ? null
                  : () {
                      s.category = 'All';
                      s.refresh();
                    },
            ),
        ],
      );
    }
    final mine = s.projects.where((p) => p.ownerId == s.uid).toList();
    return TPage(
      title: 'My projects',
      subtitle: 'Track and refine your published briefs.',
      tag: 'CLIENT / PROJECTS',
      children: [
        TButton(
          'Post another project',
          icon: Icons.add,
          onTap: () => Nav.go(context, 'post_project'),
        ),
        space,
        if (mine.isEmpty)
          EmptyState(
            icon: Icons.work_outline,
            title: 'No projects yet',
            message: 'You have not posted a project yet.',
            ctaLabel: 'Post a project',
            onCta: () => Nav.go(context, 'post_project'),
          ),
        for (final p in mine)
          Builder(
            builder: (context) {
              final applicants = s.applications
                  .where(
                    (a) =>
                        a.ownerId == s.uid &&
                        a.applicantId != s.uid &&
                        a.targetTitle == p.title,
                  )
                  .length;
              return TCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tTitle(p.title),
                    secondary(
                      'PKR ${p.budget} · ${p.status}${applicants > 0 ? ' · $applicants applicant${applicants == 1 ? '' : 's'}' : ''}',
                    ),
                    space,
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        TButton(
                          'Edit',
                          icon: Icons.edit,
                          onTap: () {
                            // Only my own projects reach the editor.
                            if (p.ownerId != s.uid) {
                              toast(
                                context,
                                'Only the project owner can edit this project',
                              );
                              return;
                            }
                            s.activeProjectId = p.id;
                            Nav.go(context, 'edit_project');
                          },
                        ),
                        TButton(
                          'Applicants',
                          outline: true,
                          icon: Icons.people_outline,
                          onTap: () => Nav.go(context, 'applications_received'),
                        ),
                        IconButton(
                          tooltip: 'Delete project',
                          onPressed: () async {
                            final ok = await confirmAction(
                              context,
                              title: 'Delete this project?',
                              message:
                                  '"${p.title}" will be permanently deleted. Applicants will no longer see it.',
                              confirmLabel: 'Delete project',
                            );
                            if (ok) {
                              s.deleteProject(p);
                              if (context.mounted) {
                                toast(context, 'Project deleted');
                              }
                            }
                          },
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}
