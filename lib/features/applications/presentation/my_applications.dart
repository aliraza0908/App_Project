import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import 'application_card.dart';

class MyApplicationsPage extends StatelessWidget {
  const MyApplicationsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final mine = s.applications.where((a) => a.applicantId == s.uid).toList();
    return TPage(
      title: 'My applications',
      subtitle: 'Track status, escrow payment and reviews.',
      tag: 'STUDENT / APPLICATIONS',
      children: [
        if (s.loading && mine.isEmpty) const SkeletonList(count: 2),
        for (final a in mine) ApplicationCard(application: a, isOwner: false),
        if (!s.loading && mine.isEmpty)
          EmptyState(
            icon: Icons.assignment_outlined,
            title: 'No applications yet',
            message:
                'Discover gigs and projects, then apply with a short proposal.',
            ctaLabel: 'Discover gigs',
            onCta: () => Nav.go(context, 'discover_gigs'),
          ),
      ],
    );
  }
}
