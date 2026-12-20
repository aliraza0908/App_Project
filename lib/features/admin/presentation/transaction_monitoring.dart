import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../payments/domain/manual_payment.dart';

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
                : docs
                      .where(
                        (d) =>
                            (d.data()['paymentStatus'] ?? 'pending') == _filter,
                      )
                      .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                        label: Text(f == 'All' ? 'All' : paymentStatusLabel(f)),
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
        ],
      ),
    );
  }
}
