import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import 'application_card.dart';

class ApplicationsReceivedPage extends StatelessWidget {
  const ApplicationsReceivedPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final received = s.applications.where((a) => a.ownerId == s.uid).toList();
    return TPage(
      title: 'Applications received',
      subtitle: 'Review submissions, fund escrow and release payment.',
      tag: 'CLIENT / APPLICATIONS',
      children: [
        if (s.loading && received.isEmpty) const SkeletonList(count: 2),
        for (final a in received) ApplicationCard(application: a, isOwner: true),
        if (!s.loading && received.isEmpty)
          EmptyState(
            icon: Icons.inbox_outlined,
            title: 'No applications yet',
            message: 'Publish a project to attract student collaborators.',
            ctaLabel: 'Post a project',
            onCta: () => Nav.go(context, 'post_project'),
          ),
      ],
    );
  }
}
