import 'package:flutter/material.dart';
import '../../../data/platform_config.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import 'admin_log.dart';

class ProjectsModerationPage extends StatelessWidget {
  const ProjectsModerationPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TPage(
      title: 'Project moderation',
      subtitle: 'Review project quality and publication status.',
      tag: 'ADMIN / PROJECTS',
      children: [
        StreamBuilder<Map<String, bool>>(
          stream: PlatformConfig.watch(),
          builder: (context, snap) {
            if (snap.data?['moderationEnabled'] == false) {
              return const EmptyState(
                icon: Icons.shield_outlined,
                title: 'Moderation tools are off',
                message:
                    'Turn Moderation tools back on in Platform settings to moderate projects.',
              );
            }
            return Column(
              children: [
                for (final p in s.projects)
                  TCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        tTitle(p.title, size: 18),
                        secondary(
                          'PKR ${p.budget} · ${p.client} · ${p.category}',
                        ),
                        space,
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final status in ['Open', 'Paused', 'Closed'])
                              ChoiceChip(
                                label: Text(status),
                                selected: p.status == status,
                                onSelected: (_) async {
                                  if (p.status == status) return;
                                  final ok = await confirmAction(
                                    context,
                                    title: 'Change project status?',
                                    message:
                                        '"${p.title}" will move from ${p.status} to $status.',
                                    confirmLabel: 'Change status',
                                    destructive: false,
                                  );
                                  if (ok) {
                                    s.setProjectStatus(p, status);
                                    await AdminLog.record(
                                      action: 'set_project_status',
                                      targetType: 'project',
                                      targetId: p.docId ?? '',
                                      details: '${p.title} -> $status',
                                    );
                                    if (context.mounted) {
                                      toast(context, 'Project is now $status');
                                    }
                                  }
                                },
                              ),
                          ],
                        ),
                        space,
                        TextButton.icon(
                          onPressed: () async {
                            final ok = await confirmAction(
                              context,
                              title: 'Delete this project?',
                              message:
                                  '"${p.title}" will be permanently deleted.',
                              confirmLabel: 'Delete project',
                            );
                            if (ok) {
                              s.deleteProject(p);
                              await AdminLog.record(
                                action: 'delete_project',
                                targetType: 'project',
                                targetId: p.docId ?? '',
                                details: p.title,
                              );
                              if (context.mounted) {
                                toast(context, 'Project deleted');
                              }
                            }
                          },
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Delete project'),
                        ),
                      ],
                    ),
                  ),
                if (s.projects.isEmpty)
                  const EmptyState(
                    icon: Icons.work_outline,
                    title: 'No projects to moderate',
                    message: 'Client project briefs will appear here.',
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
