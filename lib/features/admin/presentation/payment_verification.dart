import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../payments/domain/manual_payment.dart';
import 'admin_log.dart';

/// Admin queue for manual JazzCash/Easypaisa payments.
///
/// Lists every application in pending_verification with the submitted
/// TID and screenshot. Verify moves the escrow to funded; Reject
/// sends it back to pending with a note for the payer. Access is
/// enforced by firestore.rules (users/{uid}.role == 'admin', assigned
/// manually in Firebase Console) — this screen only renders the queue
/// the store streams for admin accounts.
class PaymentVerificationPage extends StatelessWidget {
  const PaymentVerificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final queue = s.pendingVerificationPayments;
    return TPage(
      title: 'Payment verification',
      subtitle:
          'Verify JazzCash and Easypaisa payments against the account, then fund the escrow.',
      tag: 'ADMIN / PAYMENTS',
      children: [
        if (s.loading && queue.isEmpty)
          const SkeletonList(count: 2)
        else ...[
          Row(
            children: [
              StatTile(
                '${queue.length}',
                'Pending verification',
                icon: Icons.hourglass_top_rounded,
              ),
              const SizedBox(width: 8),
              StatTile(
                'PKR ${queue.fold<int>(0, (sum, a) => sum + a.amount)}',
                'Awaiting verification',
                icon: Icons.payments_outlined,
              ),
            ],
          ),
          sectionHeader('Payments to verify'),
          for (final a in queue) _PaymentCard(application: a),
          if (queue.isEmpty)
            const EmptyState(
              icon: Icons.verified_outlined,
              title: 'Nothing to verify',
              message:
                  'When a client submits a JazzCash or Easypaisa payment, it will appear here for verification.',
            ),
          sectionHeader('Seller payouts to send'),
          const _PayoutQueue(),
        ],
      ],
    );
  }
}

class _PaymentCard extends StatefulWidget {
  const _PaymentCard({required this.application});
  final TApplication application;

  @override
  State<_PaymentCard> createState() => _PaymentCardState();
}

class _PaymentCardState extends State<_PaymentCard> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final a = widget.application;
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          tTitle(
            a.targetTitle.isEmpty ? 'Application payment' : a.targetTitle,
            size: 18,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              tag('PKR ${a.amount}'),
              tag(manualPaymentMethodLabel(a.paymentMethod)),
              tag(paymentStatusLabel(a.paymentStatus)),
            ],
          ),
          const SizedBox(height: 10),
          _row('Account number', a.paymentNumber ?? manualPaymentNumberDisplay),
          _row('Transaction ID (TID)', a.tid ?? '—'),
          if (a.applicantName.isNotEmpty) _row('Applicant', a.applicantName),
          if (a.submittedBy != null) _row('Submitted by (uid)', a.submittedBy!),
          if (a.submittedAt != null) _row('Submitted at', '${a.submittedAt}'),
          if (a.screenshotUrl != null && a.screenshotUrl!.isNotEmpty) ...[
            const SizedBox(height: 8),
            secondary('Payment screenshot'),
            const SizedBox(height: 6),
            InkWell(
              onTap: () => _viewScreenshot(context, a.screenshotUrl!),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  a.screenshotUrl!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Screenshot could not be loaded.'),
                  ),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            secondary('No screenshot attached. Verify using the TID only.'),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: LoadingButton(
                  label: 'Verify and fund escrow',
                  icon: Icons.verified_rounded,
                  busy: _busy,
                  onTap: () => _verify(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: LoadingButton(
                  label: 'Reject',
                  icon: Icons.cancel_outlined,
                  outline: true,
                  busy: _busy,
                  onTap: () => _reject(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 170, child: secondary(label)),
        Expanded(
          child: SelectableText(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  void _viewScreenshot(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: InteractiveViewer(
          child: Image.network(url, fit: BoxFit.contain),
        ),
      ),
    );
  }

  Future<void> _verify(BuildContext context) async {
    if (_busy) return;
    final a = widget.application;
    final ok = await confirmAction(
      context,
      title: 'Verify this payment?',
      message:
          'Only confirm if PKR ${a.amount} with TID ${a.tid ?? '-'} is actually in the account. Escrow will move to funded.',
      confirmLabel: 'Verify and fund',
      destructive: false,
    );
    if (!ok || !context.mounted) return;
    final s = TalaashScope.of(context);
    setState(() => _busy = true);
    try {
      await s.verifyManualPayment(a);
      await AdminLog.record(
        action: 'verify_payment',
        targetType: 'application',
        targetId: a.docId ?? '',
        details: 'PKR ${a.amount} · TID ${a.tid ?? '-'}',
      );
      if (context.mounted) {
        toast(context, 'Payment verified. Escrow is now funded.');
      }
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject(BuildContext context) async {
    if (_busy) return;
    final s = TalaashScope.of(context);
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject this payment?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'The payment will return to Pending and the payer will be asked to review and resubmit.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Note for the payer',
                hintText: 'e.g. TID does not match our records',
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
            child: const Text('Reject payment'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    setState(() => _busy = true);
    try {
      await s.rejectManualPayment(widget.application, controller.text);
      await AdminLog.record(
        action: 'reject_payment',
        targetType: 'application',
        targetId: widget.application.docId ?? '',
        details:
            'PKR ${widget.application.amount} · TID ${widget.application.tid ?? '-'}',
      );
      if (context.mounted) {
        toast(context, 'Payment rejected and returned to Pending.');
      }
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

/// Admin payout queue: escrow released to a seller waits here until an
/// admin transfers JazzCash/Easypaisa to the seller's saved payout
/// number and records the payout TID.
class _PayoutQueue extends StatelessWidget {
  const _PayoutQueue();

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance
        .collection('applications')
        .where('payoutStatus', isEqualTo: 'pending_payout');
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const SkeletonList(count: 1);
        }
        if (snap.hasError) {
          return secondary('Payout queue could not be loaded.');
        }
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return const EmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: 'No payouts waiting',
            message:
                'When escrow is released to a seller, the payout will appear here to send.',
          );
        }
        return Column(children: [for (final d in docs) _PayoutCard(doc: d)]);
      },
    );
  }
}

class _PayoutCard extends StatefulWidget {
  const _PayoutCard({required this.doc});
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;

  @override
  State<_PayoutCard> createState() => _PayoutCardState();
}

class _PayoutCardState extends State<_PayoutCard> {
  bool _busy = false;
  String? _payoutLine;

  @override
  void initState() {
    super.initState();
    _loadPayout();
  }

  Future<void> _loadPayout() async {
    final sellerId = widget.doc.data()['payoutSellerId'] as String?;
    if (sellerId == null) return;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(sellerId)
          .collection('private')
          .doc('payout')
          .get();
      final data = snap.data();
      if (!mounted) return;
      setState(() {
        _payoutLine = data == null
            ? 'Seller has not saved a payout number yet.'
            : '${data['method'] ?? 'jazzcash'} · ${data['number'] ?? ''}';
      });
    } catch (_) {
      if (mounted) {
        setState(() => _payoutLine = 'Payout number could not be loaded.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.doc.data();
    final amount = data['payoutAmount'] ?? data['amount'] ?? 0;
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          tTitle('${data['targetTitle'] ?? 'Seller payout'}', size: 18),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [tag('PKR $amount'), tag('Payout pending')],
          ),
          const SizedBox(height: 10),
          secondary('Send to: ${_payoutLine ?? 'loading…'}'),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: LoadingButton(
              label: 'Mark payout sent',
              icon: Icons.send_rounded,
              busy: _busy,
              onTap: () => _markPaid(context),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _markPaid(BuildContext context) async {
    if (_busy) return;
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Payout sent?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Only confirm after the JazzCash/Easypaisa transfer is done. Enter the payout Transaction ID (TID).',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Payout TID'),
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
            child: const Text('Mark paid'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    if (controller.text.trim().isEmpty) {
      toast(context, 'Enter the payout TID first.');
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.doc.reference.update({
        'payoutStatus': 'paid',
        'payoutTid': controller.text.trim(),
        'payoutPaidAt': FieldValue.serverTimestamp(),
        // firestore.rules requires payoutPaidBy == the admin's uid.
        'payoutPaidBy': FirebaseAuth.instance.currentUser?.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await AdminLog.record(
        action: 'mark_payout_paid',
        targetType: 'application',
        targetId: widget.doc.id,
        details: 'Payout TID ${controller.text.trim()}',
      );
      if (context.mounted) toast(context, 'Payout marked as paid.');
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
