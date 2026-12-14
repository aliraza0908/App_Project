import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../applications/presentation/application_card.dart';

/// Escrow payment overview: pending -> funded -> released.
/// In test mode no real money moves (labelled clearly); production
/// needs a Stripe account + backend — see PLAY_STORE.md.
class PaymentsOverviewPage extends StatelessWidget {
  const PaymentsOverviewPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final mine = s.applications
        .where((a) => a.ownerId == s.uid || a.applicantId == s.uid)
        .toList();
    int total(String status) => mine
        .where((a) => a.paymentStatus == status)
        .fold<int>(0, (sum, a) => sum + a.amount);
    return TPage(
      title: 'Payments',
      subtitle: 'Escrow protects both sides: fund first, release when work is done.',
      tag: 'CLIENT / PAYMENTS',
      children: [
        if (s.paymentGateway.isTestMode)
          TCard(
            color: Pal.lilac,
            child: Row(children: [
              const Icon(Icons.science_outlined, color: Pal.purple),
              const SizedBox(width: 12),
              Expanded(child: secondary(
                  'Test mode: escrow steps are simulated, no real charge. '
                  'Connect Stripe (account + backend) to take real payments.')),
            ]),
          ),
        Row(children: [
          StatTile('PKR ${total('funded')}', 'In escrow', icon: Icons.lock_outline),
          const SizedBox(width: 8),
          StatTile('PKR ${total('released')}', 'Released', icon: Icons.payments_outlined),
        ]),
        Row(children: [
          StatTile('PKR ${total('pending')}', 'Pending', icon: Icons.hourglass_empty_rounded),
          const SizedBox(width: 8),
          StatTile('PKR ${s.projects.fold<int>(0, (sum, p) => sum + p.budget)}',
              'Planned budget', icon: Icons.account_balance_wallet_outlined),
        ]),
        sectionHeader('Application payments'),
        if (s.loading && mine.isEmpty) const SkeletonList(count: 2),
        for (final a in mine)
          ApplicationCard(application: a, isOwner: a.ownerId == s.uid),
        if (!s.loading && mine.isEmpty)
          const EmptyState(
            icon: Icons.payments_outlined,
            title: 'No payments yet',
            message: 'When an application is accepted, fund escrow here and release it when the work is complete.',
          ),
      ],
    );
  }
}
