import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../payments/domain/manual_payment.dart';
import '../../payments/domain/reconciliation.dart';
import 'admin_log.dart';

/// Admin transaction monitoring: every application escrow on the
/// platform (applications collection), newest activity first, with
/// payment state, parties, TID and payout state. Read-only — money
/// moves only through Payment verification. Admins can read all
/// applications per firestore.rules; parties see only their own.
class TransactionMonitoringPage extends StatefulWidget {
  const TransactionMonitoringPage({super.key});
  @override
  State<TransactionMonitoringPage> createState() =>
      _TransactionMonitoringPageState();
}

class _TransactionMonitoringPageState extends State<TransactionMonitoringPage> {
  String _filter = 'All';
  static const _filters = [
    'All',
    'pending_verification',
    'funded',
    'released',
    'refunded',
    'pending',
    'disputes',
  ];

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance
        .collection('applications')
        .orderBy('updatedAt', descending: true)
        .limit(200);
    return TPage(
      title: 'Transaction monitoring',
      subtitle: 'Every escrow on Talaash, in one place.',
      tag: 'ADMIN / TRANSACTIONS',
      children: [
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: query.snapshots(),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting &&
                !snap.hasData) {
              return const SkeletonList(count: 2);
            }
            if (snap.hasError) {
              return const EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Transactions could not be loaded',
                message:
                    'Check your connection and admin access, then reopen this screen.',
              );
            }
            final docs = snap.data?.docs ?? const [];
            int countOf(String status) => docs
                .where(
                  (d) => (d.data()['paymentStatus'] ?? 'pending') == status,
                )
                .length;
            int amountOf(String status) => docs
                .where(
                  (d) => (d.data()['paymentStatus'] ?? 'pending') == status,
                )
                .fold(
                  0,
                  (total, d) =>
                      total + ((d.data()['amount'] as num?)?.toInt() ?? 0),
                );
            final payoutPending = docs
                .where((d) => d.data()['payoutStatus'] == 'pending_payout')
                .length;
            final recon = reconcileEscrows([
              for (final d in docs)
                EscrowLedgerEntry(
                  id: d.id,
                  paymentStatus:
                      d.data()['paymentStatus'] as String? ?? 'pending',
                  amount: (d.data()['amount'] as num?)?.toInt() ?? 0,
                  payoutStatus: d.data()['payoutStatus'] as String?,
                  payoutAmount: (d.data()['payoutAmount'] as num?)?.toInt(),
                  tid: d.data()['tid'] as String?,
                  disputeStatus: d.data()['disputeStatus'] as String?,
                ),
            ]);
            // Zero counts stay hidden.
            final stats = <Widget>[
              if (countOf('pending_verification') > 0)
                StatTile(
                  '${countOf('pending_verification')}',
                  'To verify · PKR ${amountOf('pending_verification')}',
                  icon: Icons.hourglass_top_rounded,
                ),
              if (countOf('funded') > 0)
                StatTile(
                  '${countOf('funded')}',
                  'Funded escrow · PKR ${amountOf('funded')}',
                  icon: Icons.lock_outline,
                ),
              if (payoutPending > 0)
                StatTile(
                  '$payoutPending',
                  'Payouts waiting',
                  icon: Icons.account_balance_wallet_outlined,
                ),
              if (countOf('released') > 0)
                StatTile(
                  '${countOf('released')}',
                  'Released · PKR ${amountOf('released')}',
                  icon: Icons.check_circle_outline,
                ),
            ];
            final visible = _filter == 'All'
                ? docs
                : _filter == 'disputes'
                ? docs
                      .where((d) => d.data()['disputeStatus'] == 'open')
                      .toList()
                : docs
                      .where(
                        (d) =>
                            (d.data()['paymentStatus'] ?? 'pending') == _filter,
                      )
                      .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ReconciliationCard(
                  recon: recon,
                  truncated: docs.length >= 200,
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < stats.length; i += 2)
                  Row(
                    children: [
                      stats[i],
                      if (i + 1 < stats.length) ...[
                        const SizedBox(width: 8),
                        stats[i + 1],
                      ] else
                        const Spacer(),
                    ],
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in _filters)
                      ChoiceChip(
                        label: Text(
                          f == 'All'
                              ? 'All'
                              : f == 'disputes'
                              ? 'Open disputes'
                              : paymentStatusLabel(f),
                        ),
                        selected: _filter == f,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (visible.isEmpty)
                  EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: docs.isEmpty
                        ? 'No transactions yet'
                        : 'Nothing in this state',
                    message: docs.isEmpty
                        ? 'When a client funds an escrow, it will appear here.'
                        : 'No escrow is currently ${paymentStatusLabel(_filter).toLowerCase()}.',
                  ),
                for (final doc in visible) _TransactionCard(doc: doc),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({required this.doc});
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;

  @override
  Widget build(BuildContext context) {
    final d = doc.data();
    final status = d['paymentStatus'] as String? ?? 'pending';
    final amount = (d['amount'] as num?)?.toInt() ?? 0;
    final updated = (d['updatedAt'] as Timestamp?)?.toDate();
    String line(String label, Object? value) =>
        value == null || '$value'.isEmpty ? '' : '$label: $value';
    final lines = [
      line('Order', d['status']),
      line('Applicant', d['applicantName'] ?? d['applicantId']),
      line('Owner', d['ownerId']),
      if (d['paymentMethod'] != null)
        'Method: ${manualPaymentMethodLabel(d['paymentMethod'] as String?)}',
      line('TID', d['tid']),
      line('Payout', d['payoutStatus']),
      if (d['disputeStatus'] != null)
        disputeStatusLabel(d['disputeStatus'] as String?),
      line('Dispute reason', d['disputeReason']),
      line('Resolution', d['disputeResolutionNote']),
      if (updated != null) 'Updated ${relativeTime(updated)}',
    ].where((x) => x.isNotEmpty).toList();
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: tTitle(
                  (d['targetTitle'] as String?)?.isNotEmpty == true
                      ? d['targetTitle'] as String
                      : 'Application escrow',
                  size: 17,
                ),
              ),
              tag(paymentStatusLabel(status)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'PKR $amount',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: Pal.tealDeep,
            ),
          ),
          if (lines.isNotEmpty) ...[
            const SizedBox(height: 6),
            secondary(lines.join(' · ')),
          ],
          const SizedBox(height: 6),
          SelectableText(
            'Application ID: ${doc.id}',
            style: const TextStyle(fontSize: 12),
          ),
          if (d['disputeStatus'] == 'open') ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: [
                for (final entry in disputeOutcomes.entries)
                  TextButton.icon(
                    onPressed: () => _resolve(context, entry.key),
                    icon: const Icon(Icons.gavel_outlined, size: 17),
                    label: Text(entry.value),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _resolve(BuildContext context, String outcome) async {
    final s = TalaashScope.of(context);
    final d = doc.data();
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(disputeOutcomes[outcome]!),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            secondary(
              'Both parties will see this note. '
              '${outcome == 'release'
                  ? 'The seller payout will enter the payout queue.'
                  : outcome == 'refund'
                  ? 'The payer gets PKR ${d['amount']} back from escrow; transfer it to their payer number and keep the TID.'
                  : 'The escrow stays exactly as it is now.'}',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Resolution note',
                hintText: 'Why this decision?',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Resolve dispute'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final isGig = d['targetType'] == 'gig';
    try {
      await s.resolveDispute(
        applicationId: doc.id,
        outcome: outcome,
        note: controller.text,
        paymentStatus: d['paymentStatus'] as String? ?? 'pending',
        payoutStatus: d['payoutStatus'] as String?,
        amount: (d['amount'] as num?)?.toInt() ?? 0,
        sellerId: (isGig ? d['ownerId'] : d['applicantId']) as String?,
        payerId: (isGig ? d['applicantId'] : d['ownerId']) as String?,
        targetTitle: d['targetTitle'] as String? ?? 'your escrow',
      );
      await AdminLog.record(
        action: 'resolve_dispute_$outcome',
        targetType: 'application',
        targetId: doc.id,
        details: controller.text.trim(),
      );
      if (context.mounted) toast(context, 'Dispute resolved.');
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    }
  }
}

/// Reconciliation: every verified rupee accounted for, or the exact
/// anomalies listed. Computed live from the same documents below.
class _ReconciliationCard extends StatelessWidget {
  const _ReconciliationCard({required this.recon, required this.truncated});
  final ReconciliationSummary recon;
  final bool truncated;

  @override
  Widget build(BuildContext context) {
    String row(String label, int count, int amount) =>
        '$label: $count · PKR $amount';
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                recon.balanced
                    ? Icons.verified_outlined
                    : Icons.warning_amber_outlined,
                color: recon.balanced ? Pal.tealDeep : Colors.red,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: tTitle(
                  recon.balanced
                      ? 'Escrow ledger balanced'
                      : 'Escrow ledger needs attention',
                  size: 17,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          secondary(
            [
              'Verified into escrow: PKR ${recon.verifiedInflowAmount}',
              row('Held in escrow', recon.heldCount, recon.heldAmount),
              row(
                'Payout pending',
                recon.payoutPendingCount,
                recon.payoutPendingAmount,
              ),
              row(
                'Paid out to sellers',
                recon.paidOutCount,
                recon.paidOutAmount,
              ),
              row(
                'Refunded to payers',
                recon.refundedCount,
                recon.refundedAmount,
              ),
              row(
                'Awaiting verification',
                recon.toVerifyCount,
                recon.toVerifyAmount,
              ),
              if (recon.openDisputeCount > 0)
                row(
                  'Frozen by open disputes',
                  recon.openDisputeCount,
                  recon.openDisputeAmount,
                ),
            ].join('\n'),
          ),
          if (recon.verifiedInflowAmount != recon.accountedAmount) ...[
            const SizedBox(height: 8),
            secondary(
              'Mismatch: verified PKR ${recon.verifiedInflowAmount} but accounted PKR ${recon.accountedAmount}.',
            ),
          ],
          for (final anomaly in recon.anomalies) ...[
            const SizedBox(height: 6),
            secondary('• $anomaly'),
          ],
          if (truncated) ...[
            const SizedBox(height: 8),
            secondary(
              'Showing the newest 200 escrows; totals cover those only.',
            ),
          ],
        ],
      ),
    );
  }
}
