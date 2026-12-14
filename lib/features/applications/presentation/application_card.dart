import 'package:flutter/material.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../payments/domain/payment_gateway.dart';

/// One application with status, escrow payment state and actions.
/// Owner decides (shortlist/accept/complete, fund/release/refund);
/// both sides can review once the work is Completed.
class ApplicationCard extends StatelessWidget {
  const ApplicationCard({super.key, required this.application, required this.isOwner});
  final TApplication application;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final a = application;
    final title = a.targetTitle.isNotEmpty
        ? a.targetTitle
        : (s.project(a.projectId)?.title ?? 'Application');
    return TCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        tTitle(title, size: 18),
        if (isOwner && a.applicantName.isNotEmpty) ...[
          const SizedBox(height: 4),
          secondary('From ${a.applicantName}'),
        ],
        const SizedBox(height: 8),
        secondary(a.message),
        const SizedBox(height: 12),
        Wrap(spacing: 6, runSpacing: 6, children: [
          tag(a.status),
          tag('Payment: ${a.paymentStatus}'),
          if (a.amount > 0) tag('PKR ${a.amount}'),
          if (s.paymentGateway.isTestMode) tag('Test mode'),
        ]),
        if (isOwner) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 4, children: [
            for (final status in ['Shortlisted', 'Accepted', 'Completed', 'Rejected'])
              TextButton(
                onPressed: a.status == status ? null : () => s.updateApplication(a, status),
                child: Text(status),
              ),
          ]),
          Wrap(spacing: 4, children: [
            if (canTransitionPayment(a.paymentStatus, 'funded'))
              TextButton.icon(
                onPressed: () => _pay(context, 'funded'),
                icon: const Icon(Icons.lock_outline, size: 17),
                label: const Text('Fund escrow'),
              ),
            if (canTransitionPayment(a.paymentStatus, 'released'))
              TextButton.icon(
                onPressed: () => _pay(context, 'released'),
                icon: const Icon(Icons.payments_outlined, size: 17),
                label: const Text('Release payment'),
              ),
            if (canTransitionPayment(a.paymentStatus, 'refunded'))
              TextButton.icon(
                onPressed: () => _pay(context, 'refunded'),
                icon: const Icon(Icons.undo_rounded, size: 17),
                label: const Text('Refund'),
              ),
          ]),
        ],
        if (a.status == 'Completed' && a.docId != null && !s.hasReviewed(a.docId!)) ...[
          const SizedBox(height: 8),
          TButton('Leave a review', icon: Icons.star_outline_rounded,
              onTap: () => _review(context)),
        ],
        if (a.status == 'Completed' && a.docId != null && s.hasReviewed(a.docId!)) ...[
          const SizedBox(height: 8),
          secondary('You reviewed this work. Thank you!'),
        ],
      ]),
    );
  }

  Future<void> _pay(BuildContext context, String next) async {
    final s = TalaashScope.of(context);
    try {
      await s.changePaymentStatus(application, next);
      if (context.mounted) toast(context, 'Payment is now $next');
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
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  onPressed: () => setState(() => rating = i),
                  icon: Icon(i <= rating ? Icons.star_rounded : Icons.star_border_rounded,
                      color: const Color(0xFFE3A008), size: 32),
                ),
            ]),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Review (optional)'),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Submit review')),
          ],
        ),
      ),
    );
    if (submitted != true || !context.mounted) return;
    try {
      await s.submitReview(application, rating, controller.text.trim());
      if (context.mounted) toast(context, 'Review submitted');
    } catch (e) {
      if (context.mounted) toast(context, 'Could not submit review. Try again.');
    }
  }
}
