import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../applications/presentation/application_card.dart';

/// Escrow payment overview:
/// pending -> pending_verification -> funded -> released.
/// Funding is manual via JazzCash/Easypaisa with admin verification.
/// Totals are split by direction: money YOU funded as payer vs money
/// YOU will receive as seller (gig owner or project applicant).
class PaymentsOverviewPage extends StatelessWidget {
  const PaymentsOverviewPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final mine = s.applications
        .where((a) => a.ownerId == s.uid || a.applicantId == s.uid)
        .toList();
    int total(bool Function(TApplication) where) =>
        mine.where(where).fold<int>(0, (sum, a) => sum + a.amount);
    final youFunded = total(
      (a) =>
          s.isPayer(a) &&
          (a.paymentStatus == 'funded' || a.paymentStatus == 'released'),
    );
    final youWillReceive = total(
      (a) => s.isSeller(a) && a.paymentStatus == 'funded',
    );
    final payoutPending = total(
      (a) =>
          s.isSeller(a) &&
          a.paymentStatus == 'released' &&
          s.payoutStatusFor(a) == 'pending_payout',
    );
    final pendingVerification = total(
      (a) => s.isPayer(a) && a.paymentStatus == 'pending_verification',
    );
    return TPage(
      title: 'Payments',
      subtitle:
          'Escrow protects both sides: fund first, release when the work is done.',
      tag: 'PAYMENTS',
      children: [
        TCard(
          color: Pal.lilac,
          child: Row(
            children: [
              const Icon(Icons.payments_outlined, color: Pal.purple),
              const SizedBox(width: 12),
              Expanded(
                child: secondary(
                  'Fund escrow with JazzCash or Easypaisa, then submit your '
                  'Transaction ID (TID) and the number you paid from. Our team '
                  'verifies the payment before the escrow is funded. After '
                  'release, our team transfers the payout to the seller.',
                ),
              ),
            ],
          ),
        ),
        if (s.loadError != null) TCard(child: secondary(s.loadError!)),
        Row(
          children: [
            StatTile('PKR $youFunded', 'You funded', icon: Icons.lock_outline),
            const SizedBox(width: 8),
            StatTile(
              'PKR $youWillReceive',
              'You will receive',
              icon: Icons.payments_outlined,
            ),
          ],
        ),
        Row(
          children: [
            StatTile(
              'PKR $pendingVerification',
              'Pending verification',
              icon: Icons.hourglass_top_rounded,
            ),
            const SizedBox(width: 8),
            StatTile(
              'PKR $payoutPending',
              'Payout pending',
              icon: Icons.hourglass_empty_rounded,
            ),
          ],
        ),
        sectionHeader('Application payments'),
        if (s.loading && mine.isEmpty) const SkeletonList(count: 2),
        for (final a in mine)
          ApplicationCard(application: a, isOwner: a.ownerId == s.uid),
        if (!s.loading && mine.isEmpty)
          const EmptyState(
            icon: Icons.payments_outlined,
            title: 'No payments yet',
            message:
                'When an application is accepted, the payer funds escrow here and releases it when the work is complete.',
          ),
      ],
    );
  }
}
