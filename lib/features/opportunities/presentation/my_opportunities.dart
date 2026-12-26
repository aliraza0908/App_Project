import 'package:flutter/material.dart';

import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../data/opportunity_repository.dart';
import '../domain/opportunity.dart';
import 'opportunities_page.dart';
import 'opportunity_form.dart';
import 'opportunity_widgets.dart';

/// Company view: my posted opportunities in every state (pending
/// approval, live, expired, rejected) with application counts, and
/// the applicants for each with status actions.
class MyOpportunitiesPage extends StatelessWidget {
  const MyOpportunitiesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final repo = OpportunityRepository();
    return TPage(
      title: 'My opportunities',
      subtitle:
          'Listings you posted, their approval state, and the '
          'students who applied with their profile CV.',
      tag: 'COMPANY / OPPORTUNITIES',
      children: [
        neverPayBanner(),
        TButton(
          'Post an opportunity',
          icon: Icons.add_rounded,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const OpportunityFormPage()),
          ),
        ),
        const SizedBox(height: 16),
        if (s.uid == null)
          TCard(child: secondary('Please sign in again.'))
        else
          StreamBuilder<List<Opportunity>>(
            stream: repo.watchMine(s.uid!),
            builder: (context, snapshot) {
              final mine = snapshot.data ?? const <Opportunity>[];
              return opportunityStreamBody<List<Opportunity>>(
                snapshot: snapshot,
                emptyMessage:
                    'You have not posted any opportunity yet. Post a '
                    'scholarship, internship, job or gig — an admin '
                    'approves it before students can apply.',
                isEmpty: (_) => mine.isEmpty,
                children: (_) => [
                  for (final o in mine)
                    _MyOpportunityCard(opportunity: o, repo: repo),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _MyOpportunityCard extends StatelessWidget {
  const _MyOpportunityCard({required this.opportunity, required this.repo});
  final Opportunity opportunity;
  final OpportunityRepository repo;

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final o = opportunity;
    return OpportunityCard(
      opportunity: o,
      showCount: true,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OpportunityDetailPage(opportunity: o),
        ),
      ),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (o.status == 'pending')
            secondary(
              'Waiting for admin approval — students cannot see '
              'this listing yet.',
            ),
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: repo.watchReceivedApplications(s.uid ?? ''),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return secondary('Applications could not be loaded.');
              }
              if (!snapshot.hasData) {
                return secondary('Loading applications…');
              }
              return OpportunityApplicants(
                opportunity: o,
                applications: snapshot.data!,
              );
            },
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            children: [
              TextButton.icon(
                onPressed: () => Nav.go(context, 'applications_received'),
                icon: const Icon(Icons.inbox_outlined, size: 17),
                label: const Text('All applications received'),
              ),
              TextButton.icon(
                onPressed: () async {
                  final ok = await confirmAction(
                    context,
                    title: 'Delete this listing?',
                    message:
                        '"${o.title}" will be removed. Applications '
                        'already received stay in your inbox.',
                    confirmLabel: 'Delete listing',
                  );
                  if (!ok || !context.mounted) return;
                  try {
                    await repo.deleteOpportunity(o.id);
                    if (context.mounted) toast(context, 'Listing deleted');
                  } catch (_) {
                    if (context.mounted) {
                      toast(context, 'Listing could not be deleted.');
                    }
                  }
                },
                icon: const Icon(Icons.delete_outline, size: 17),
                label: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
