import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../payments/domain/manual_payment.dart';
import '../../payments/domain/payment_gateway.dart';
import '../../payments/domain/reconciliation.dart';
import '../../product/domain/product_logic.dart';

/// One application with status, escrow payment state and actions.
///
/// Roles depend on the target:
/// - Gig: applicant is the BUYER (payer), gig owner is the seller.
/// - Project: project owner is the client (payer), applicant is the
///   seller who does the work.
/// The target owner decides status (shortlist/accept/complete/reject)
/// through the gated flow; only the payer funds/releases/refunds,
/// and funding opens only once the application is Accepted. The
/// applicant can withdraw while Pending/Shortlisted. Both sides can
/// review once Completed.
class ApplicationCard extends StatelessWidget {
  const ApplicationCard({
    super.key,
    required this.application,
    required this.isOwner,
  });
  final TApplication application;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final a = application;
    final title = a.targetTitle.isNotEmpty
        ? a.targetTitle
        : (s.project(a.projectId)?.title ?? 'Application');
    final isPayer = s.isPayer(a);
    final isSeller = s.isSeller(a);
    final isApplicant = a.applicantId != null && a.applicantId == s.uid;
    final payoutStatus = s.payoutStatusFor(a);
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          tTitle(title, size: 18),
          if (isOwner && a.applicantName.isNotEmpty) ...[
            const SizedBox(height: 4),
            secondary('From ${a.applicantName}'),
          ],
          const SizedBox(height: 8),
          secondary(a.message),
          if (a.cv.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if ('${a.cv['university'] ?? ''}'.isNotEmpty)
                  tag('${a.cv['university']}'),
                if ('${a.cv['degree'] ?? ''}'.isNotEmpty)
                  tag('${a.cv['degree']}'),
                if (a.cv['semester'] != null)
                  tag('Semester ${a.cv['semester']}'),
                if (a.cv['cgpa'] != null)
                  tag('CGPA ${(a.cv['cgpa'] as num).toStringAsFixed(2)}'),
                if ('${a.cv['affiliation'] ?? ''}'.isNotEmpty)
                  tag('${a.cv['affiliation']}'),
                for (final skill in (a.cv['skills'] as List? ?? const []))
                  tag('$skill'),
              ],
            ),
          ],
          if (isOwner && a.applicantId != null) ...[
            const SizedBox(height: 10),
            TButton(
              'View applicant profile',
              outline: true,
              icon: Icons.person_outline,
              onTap: () {
                final applicant = s.members
                    .where((m) => m.uid == a.applicantId)
                    .firstOrNull;
                if (applicant != null) {
                  s.activeMemberId = applicant.id;
                  Nav.go(context, 'talent_profile');
                } else {
                  toast(context, 'Applicant profile is not loaded yet');
                }
              },
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              tag(a.status),
              if (a.targetType == 'opportunity')
                tag('Opportunity — no fee, no escrow')
              else
                tag('Payment: ${paymentStatusLabel(a.paymentStatus)}'),
              if (a.amount > 0) tag('PKR ${a.amount}'),
              if (a.paymentMethod != null)
                tag(manualPaymentMethodLabel(a.paymentMethod)),
              if (payoutStatus == 'pending_payout') tag('Payout pending'),
              if (payoutStatus == 'paid') tag('Payout paid'),
              if (a.disputeStatus != null)
                tag(disputeStatusLabel(a.disputeStatus)),
            ],
          ),
          if (a.paymentStatus == 'pending_verification') ...[
            const SizedBox(height: 8),
            secondary(
              'Payment submitted${a.tid != null ? ' (TID: ${a.tid})' : ''}. '
              'It is pending verification by our team. Once verified, the escrow will be funded.',
            ),
          ],
          if (a.paymentStatus == 'pending' &&
              a.rejectionNote != null &&
              a.rejectionNote!.isNotEmpty) ...[
            const SizedBox(height: 8),
            secondary(
              'Your last payment could not be verified: ${a.rejectionNote} '
              'Please pay again and submit the new Transaction ID (TID).',
            ),
          ],
          if (a.paymentStatus == 'funded') ...[
            const SizedBox(height: 8),
            secondary(
              isPayer
                  ? 'Escrow is funded. Release the payment when the work is complete.'
                  : 'Escrow is funded. The payer releases it when the work is complete.',
            ),
          ],
          if (disputeFreezesMoney(a.disputeStatus)) ...[
            const SizedBox(height: 8),
            secondary(
              'A dispute is open${a.disputeReason != null ? ': ${a.disputeReason}' : ''}. '
              'The escrow money is frozen until our team reviews both sides and resolves it.',
            ),
          ],
          if (a.disputeStatus != null &&
              a.disputeStatus != 'open' &&
              (a.disputeResolutionNote?.isNotEmpty ?? false)) ...[
            const SizedBox(height: 8),
            secondary('Resolution: ${a.disputeResolutionNote}'),
          ],
          if (a.paymentStatus == 'released' &&
              payoutStatus == 'pending_payout') ...[
            const SizedBox(height: 8),
            secondary(
              isSeller
                  ? 'Payment released. Our team will transfer PKR ${a.amount} to your saved JazzCash/Easypaisa payout number.'
                  : 'Payment released. Payout to the seller is pending with our team.',
            ),
            if (isSeller && s.payoutNumber.isEmpty) ...[
              const SizedBox(height: 8),
              TButton(
                'Add payout number',
                icon: Icons.payments_outlined,
                onTap: () => _payoutDialog(context),
              ),
            ],
          ],
          if (a.paymentStatus == 'released' && payoutStatus == 'paid') ...[
            const SizedBox(height: 8),
            secondary('Payout transferred to the seller.'),
          ],
          if (isOwner) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: [
                for (final status in [
                  'Shortlisted',
                  'Accepted',
                  'Completed',
                  'Rejected',
                ])
                  if (canTransitionApplicationStatus(
                    a.status,
                    status,
                    paymentStatus: a.paymentStatus,
                  ))
                    TextButton(
                      onPressed: () => _status(context, status),
                      child: Text(status),
                    ),
              ],
            ),
            if (a.status == 'Accepted' && a.paymentStatus == 'pending')
              secondary(
                a.targetType == 'gig'
                    ? 'Accepted. The buyer can now fund escrow.'
                    : 'Accepted. Fund escrow so the work can start safely.',
              ),
            if (a.status == 'Accepted' &&
                a.paymentStatus != 'funded' &&
                a.paymentStatus != 'released' &&
                a.paymentStatus != 'not_applicable')
              secondary('Completed unlocks after escrow is funded.'),
          ],
          if (isApplicant &&
              canTransitionApplicationStatus(
                a.status,
                'Withdrawn',
                paymentStatus: a.paymentStatus,
              )) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: () => _status(context, 'Withdrawn'),
              icon: const Icon(Icons.undo_rounded, size: 17),
              label: const Text('Withdraw application'),
            ),
          ],
          if (isPayer) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              children: [
                if (a.status == 'Accepted' &&
                    canTransitionPayment(
                      a.paymentStatus,
                      'pending_verification',
                    ))
                  TextButton.icon(
                    onPressed: () => Nav.open(context, 'manual_payment', a),
                    icon: const Icon(Icons.lock_outline, size: 17),
                    label: const Text('Fund escrow (JazzCash / Easypaisa)'),
                  ),
                if (!disputeFreezesMoney(a.disputeStatus) &&
                    canTransitionPayment(a.paymentStatus, 'released'))
                  TextButton.icon(
                    onPressed: () => _pay(context, 'released'),
                    icon: const Icon(Icons.payments_outlined, size: 17),
                    label: const Text('Release payment'),
                  ),
                if (!disputeFreezesMoney(a.disputeStatus) &&
                    canTransitionPayment(a.paymentStatus, 'refunded'))
                  TextButton.icon(
                    onPressed: () => _pay(context, 'refunded'),
                    icon: const Icon(Icons.undo_rounded, size: 17),
                    label: const Text('Refund'),
                  ),
              ],
            ),
          ],
          if (canRaiseDispute(
            paymentStatus: a.paymentStatus,
            payoutStatus: payoutStatus,
            disputeStatus: a.disputeStatus,
          )) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: () => _dispute(context),
              icon: const Icon(Icons.gavel_outlined, size: 17),
              label: const Text('Raise a dispute'),
            ),
          ],
          if (a.status == 'Completed' &&
              a.docId != null &&
              !s.hasReviewed(a.docId!)) ...[
            const SizedBox(height: 8),
            TButton(
              'Leave a review',
              icon: Icons.star_outline_rounded,
              onTap: () => _review(context),
            ),
          ],
          if (a.status == 'Completed' &&
              a.docId != null &&
              s.hasReviewed(a.docId!)) ...[
            const SizedBox(height: 8),
            secondary('You reviewed this work. Thank you!'),
          ],
        ],
      ),
    );
  }

  Future<void> _status(BuildContext context, String status) async {
    final s = TalaashScope.of(context);
    final ok = await s.updateApplication(application, status);
    if (!context.mounted) return;
    toast(
      context,
      ok
          ? 'Application is now $status'
          : (s.lastWriteError ?? 'Could not update status.'),
    );
  }

  Future<void> _pay(BuildContext context, String next) async {
    final s = TalaashScope.of(context);
    try {
      await s.changePaymentStatus(application, next);
      if (context.mounted) {
        toast(
          context,
          next == 'released'
              ? 'Payment released. Payout to the seller is pending with our team.'
              : 'Payment is now $next',
        );
      }
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    }
  }

  Future<void> _payoutDialog(BuildContext context) async {
    final s = TalaashScope.of(context);
    var method = s.payoutMethod;
    final controller = TextEditingController(text: s.payoutNumber);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Payout number'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              secondary(
                'Where should our team send your payout? This number stays private.',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final entry in manualPaymentMethods.entries)
                    ChoiceChip(
                      label: Text(entry.value),
                      selected: method == entry.key,
                      onSelected: (_) => setState(() => method = entry.key),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'JazzCash / Easypaisa number',
                  hintText: '03XX-XXXXXXX',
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
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved != true || !context.mounted) return;
    try {
      await s.savePayoutDetails(controller.text.trim(), method);
      if (context.mounted) toast(context, 'Payout number saved');
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    }
  }

  Future<void> _dispute(BuildContext context) async {
    final s = TalaashScope.of(context);
    final controller = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Raise a dispute'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            secondary(
              'Tell our team what went wrong. The escrow money stays frozen '
              'until we review both sides and decide: release to the seller, '
              'refund to the payer, or keep the escrow as it is.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'What happened?',
                hintText: 'Describe the problem clearly',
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
            child: const Text('Open dispute'),
          ),
        ],
      ),
    );
    if (submitted != true || !context.mounted) return;
    try {
      await s.raiseDispute(application, controller.text);
      if (context.mounted) {
        toast(
          context,
          'Dispute opened. The escrow is frozen while our team reviews it.',
        );
      }
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    }
  }

  Future<void> _review(BuildContext context) async {
    final s = TalaashScope.of(context);
    var rating = 5;
    final controller = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Rate this work'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      onPressed: () => setState(() => rating = i),
                      icon: Icon(
                        i <= rating
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: const Color(0xFFE3A008),
                        size: 32,
                      ),
                    ),
                ],
              ),
              TextField(
                controller: controller,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Review (optional)',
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
              child: const Text('Submit review'),
            ),
          ],
        ),
      ),
    );
    if (submitted != true || !context.mounted) return;
    try {
      await s.submitReview(application, rating, controller.text.trim());
      if (context.mounted) toast(context, 'Review submitted');
    } catch (e) {
      if (context.mounted) toast(context, 'Could not submit review: $e');
    }
  }
}
