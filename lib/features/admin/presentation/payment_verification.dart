import 'package:flutter/material.dart';

import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../payments/domain/manual_payment.dart';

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
        if (s.role != 'admin')
          const TCard(
            child: Text(
              'This screen is for administrators only. Admin access is assigned in Firebase Console (users/{uid}.role = "admin").',
            ),
          )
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
        ],
      ],
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.application});
  final TApplication application;

  @override
  Widget build(BuildContext context) {
    final a = application;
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
                child: TButton(
                  'Verify and fund escrow',
                  icon: Icons.verified_rounded,
                  onTap: () => _verify(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TButton(
                  'Reject',
                  icon: Icons.cancel_outlined,
                  outline: true,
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
    final s = TalaashScope.of(context);
    try {
      await s.verifyManualPayment(application);
      if (context.mounted) {
        toast(context, 'Payment verified. Escrow is now funded.');
      }
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    }
  }

  Future<void> _reject(BuildContext context) async {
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
    try {
      await s.rejectManualPayment(application, controller.text);
      if (context.mounted) {
        toast(context, 'Payment rejected and returned to Pending.');
      }
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    }
  }
}
