import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import 'application_card.dart';

/// Owner applicants list, grouped by opportunity. Each applicant
/// card shows their profile-CV snapshot and links to their profile.
class ApplicationsReceivedPage extends StatelessWidget {
  const ApplicationsReceivedPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final received = s.applications.where((a) => a.ownerId == s.uid).toList();
    final groups = <String, List<TApplication>>{};
    for (final a in received) {
      final key = a.targetTitle.isNotEmpty
          ? a.targetTitle
          : (s.project(a.projectId)?.title ?? 'Application');
      groups.putIfAbsent(key, () => []).add(a);
    }
    return TPage(
      title: 'Applicants',
      subtitle:
          'Review profile CVs, shortlist, fund escrow and release payment.',
      tag: 'CLIENT / APPLICANTS',
      children: [
        if (s.loading && received.isEmpty) const SkeletonList(count: 2),
        for (final entry in groups.entries) ...[
          sectionHeader(
            '${entry.key} · ${entry.value.length} applicant${entry.value.length == 1 ? '' : 's'}',
          ),
          for (final a in entry.value)
            ApplicationCard(application: a, isOwner: true),
        ],
        if (!s.loading && received.isEmpty)
          EmptyState(
            icon: Icons.inbox_outlined,
            title: 'No applicants yet',
            message:
                'Publish a project and students will apply with their profile CV.',
            ctaLabel: 'Post a project',
            onCta: () => Nav.go(context, 'post_project'),
          ),
      ],
    );
  }
}
