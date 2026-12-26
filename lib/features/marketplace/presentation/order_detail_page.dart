import '../../../shared/pick_photo.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../payments/domain/manual_payment.dart';
import '../data/marketplace_repository.dart';
import '../domain/marketplace_logic.dart';
import 'marketplace_widgets.dart';

String _dateLabel(DateTime? value) {
  if (value == null) return '';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final h = value.hour.toString().padLeft(2, '0');
  final m = value.minute.toString().padLeft(2, '0');
  return '${value.day} ${months[value.month - 1]} ${value.year}, $h:$m';
}

/// Order room: timeline, delivery countdown, manual escrow payment,
/// deliver / revision / accept / dispute actions and the buyer's
/// review after completion. Buttons appear only for the party and
/// status the domain rules allow; firestore.rules enforce the same.
class MarketplaceOrderDetailPage extends StatefulWidget {
  const MarketplaceOrderDetailPage({super.key});
  @override
  State<MarketplaceOrderDetailPage> createState() =>
      _MarketplaceOrderDetailPageState();
}

class _MarketplaceOrderDetailPageState
    extends State<MarketplaceOrderDetailPage> {
  final _repo = MarketplaceRepository();
  Timer? _ticker;
  bool _busy = false;

  // Payment form
  String _method = 'jazzcash';
  final _tid = TextEditingController();
  final _payerNumber = TextEditingController();
  Uint8List? _screenshotBytes;
  String? _screenshotName;

  // Review form
  int _rating = 0, _communication = 0, _service = 0, _recommend = 0;
  final _reviewText = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Keeps the delivery countdown honest while the page is open.
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _tid.dispose();
    _payerNumber.dispose();
    _reviewText.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) toast(context, success);
    } on MarketplaceException catch (e) {
      if (mounted) toast(context, e.message);
    } catch (_) {
      if (mounted) {
        toast(context, 'Something went wrong. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _promptText({
    required String title,
    required String hint,
    String confirmLabel = 'Submit',
    int maxLines = 4,
  }) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          maxLines: maxLines,
          autofocus: true,
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    controller.dispose();
    return (result == null || result.isEmpty) ? null : result;
  }

  Future<bool> _confirm(String title, String message, String label) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(label),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _deliver(MarketplaceOrder order) async {
    final message = await _promptText(
      title: 'Deliver your work',
      hint: 'Describe what you delivered and where the buyer can find it',
      confirmLabel: 'Deliver',
    );
    if (message == null || !mounted) return;
    await _run(
      () => _repo.deliverOrder(order, message: message),
      'Delivery sent. The buyer can accept or request a revision.',
    );
  }

  Future<void> _submitPayment(MarketplaceOrder order) async {
    final store = TalaashScope.of(context);
    await _run(() async {
      var screenshotUrl = '';
      if (_screenshotBytes != null && _screenshotName != null) {
        screenshotUrl = await store.mediaRepository.uploadPaymentScreenshot(
          applicationId: order.id,
          uid: store.uid ?? '',
          bytes: _screenshotBytes!,
          filename: _screenshotName!,
        );
      }
      await _repo.submitPayment(
        order,
        paymentMethod: _method,
        tid: _tid.text,
        payerNumber: _payerNumber.text,
        screenshotUrl: screenshotUrl,
      );
    }, 'Payment submitted. An admin will verify it and start the order.');
  }

  Future<void> _contactOther(MarketplaceOrder order, bool asBuyer) async {
    final store = TalaashScope.of(context);
    final other = memberFor(store, asBuyer ? order.sellerId : order.buyerId);
    if (other == null) {
      toast(context, 'Profile is still loading. Please try again shortly.');
      return;
    }
    final opened = await TalaashScope.messages(context).startChatWith(other);
    if (!mounted) return;
    if (opened) {
      Nav.go(context, 'chat_conversation');
    } else {
      toast(context, 'Could not start the conversation.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderId = ModalRoute.of(context)?.settings.arguments as String? ?? '';
    final store = TalaashScope.of(context);
    return StreamBuilder<MarketplaceOrder?>(
      stream: _repo.watchOrder(orderId),
      builder: (context, snap) {
        if (snap.hasError) {
          return TPage(
            title: 'Order unavailable',
            tag: 'MARKETPLACE / ORDER',
            children: [marketplaceStreamError(snap.error)],
          );
        }
        if (!snap.hasData) {
          return const TPage(
            title: 'Loading order',
            tag: 'MARKETPLACE / ORDER',
            children: [SkeletonList(count: 2)],
          );
        }
        final order = snap.data;
        if (order == null) {
          return const TPage(
            title: 'Order unavailable',
            subtitle: 'This order may have been removed.',
            tag: 'MARKETPLACE / ORDER',
            children: [],
          );
        }
        final uid = store.uid ?? '';
        final asBuyer = order.buyerId == uid;
        final asSeller = order.sellerId == uid;
        final isAdmin = store.role == 'admin';
        final now = DateTime.now();
        final autoEligible = isAutoCompleteEligible(
          status: order.status,
          paymentStatus: order.paymentStatus,
          deliveredAt: order.deliveredAt,
          now: now,
        );
        return TPage(
          title: order.gigTitle,
          subtitle:
              '${order.packageName} package · ${formatPkr(order.total)} · '
              '${asBuyer ? 'Seller: ${order.sellerName}' : 'Buyer: ${order.buyerName}'}',
          tag: 'MARKETPLACE / ORDER',
          children: [
            TCard(
              color: Pal.lilac,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      orderStatusChip(order.status),
                      const SizedBox(width: 8),
                      tag(orderPaymentLabel(order.paymentStatus)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _row('Order total', formatPkr(order.total)),
                  _row(
                    'Delivery time',
                    '${order.deliveryDays} day${order.deliveryDays == 1 ? '' : 's'}',
                  ),
                  _row(
                    'Revisions',
                    '${order.revisionsUsed} of ${order.revisionsAllowed} used',
                  ),
                  if (order.createdAt != null)
                    _row('Placed', _dateLabel(order.createdAt)),
                  if (order.dueAt != null && order.isActive) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          isLate(dueAt: order.dueAt, now: now)
                              ? Icons.timer_off_outlined
                              : Icons.timer_outlined,
                          size: 18,
                          color: isLate(dueAt: order.dueAt, now: now)
                              ? Colors.redAccent
                              : Pal.tealDeep,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${formatCountdown(dueAt: order.dueAt, now: now)} '
                          '(due ${_dateLabel(order.dueAt)})',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: deliveryProgress(
                        startedAt: order.startedAt,
                        dueAt: order.dueAt,
                        now: now,
                      ),
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(6),
                      color: isLate(dueAt: order.dueAt, now: now)
                          ? Colors.redAccent
                          : Pal.olive,
                    ),
                  ],
                  if (order.status == OrderStatus.delivered &&
                      order.deliveredAt != null) ...[
                    const SizedBox(height: 8),
                    secondary(
                      'Delivered ${_dateLabel(order.deliveredAt)}. '
                      'If the buyer does not respond, this order can '
                      'auto-complete on ${_dateLabel(autoCompleteAt(order.deliveredAt))}.',
                    ),
                  ],
                ],
              ),
            ),

            // Escrow payment (buyer, before funding)
            if (asBuyer && order.status == OrderStatus.pendingPayment)
              _paymentCard(order),
            if (order.status == OrderStatus.pendingVerification)
              TCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tTitle('Payment verification in progress', size: 17),
                    const SizedBox(height: 8),
                    secondary(
                      'Your ${manualPaymentMethodLabel(order.paymentMethod)} '
                      'payment (TID ${order.tid}) is being checked by an '
                      'admin. The delivery clock starts once escrow is funded.',
                    ),
                  ],
                ),
              ),

            // Requirements answers
            if (order.requirementAnswers.isNotEmpty) ...[
              sectionHeader('Buyer requirements'),
              TCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in order.requirementAnswers.entries) ...[
                      Text(
                        e.key,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      secondary(e.value.isEmpty ? '—' : e.value),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ],
            if (order.extras.isNotEmpty) ...[
              sectionHeader('Selected extras'),
              TCard(
                child: Column(
                  children: [
                    for (final extra in order.extras)
                      _row(extra.title, formatPkr(extra.price)),
                  ],
                ),
              ),
            ],

            // Delivery / revision / dispute notes
            if (order.deliveryMessage.isNotEmpty) ...[
              sectionHeader('Latest delivery'),
              TCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    secondary(order.deliveryMessage),
                    if (order.deliveryAttachmentUrl.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SelectableText(order.deliveryAttachmentUrl),
                    ],
                  ],
                ),
              ),
            ],
            if (order.status == OrderStatus.revisionRequested &&
                order.revisionNote.isNotEmpty)
              TCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tTitle('Revision requested', size: 17),
                    const SizedBox(height: 8),
                    secondary(order.revisionNote),
                  ],
                ),
              ),
            if (order.status == OrderStatus.disputed) ...[
              TCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tTitle('Dispute open', size: 17),
                    const SizedBox(height: 8),
                    secondary(
                      '${order.disputeReason}\n\nEscrow is frozen until an admin decides.',
                    ),
                  ],
                ),
              ),
            ],
            if (order.resolutionNote.isNotEmpty)
              TCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tTitle('Admin decision', size: 17),
                    const SizedBox(height: 8),
                    secondary(order.resolutionNote),
                  ],
                ),
              ),

            // Actions
            sectionHeader('Actions'),
            TCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (asSeller &&
                      (order.status == OrderStatus.inProgress ||
                          order.status == OrderStatus.revisionRequested))
                    _action(
                      order.status == OrderStatus.revisionRequested
                          ? 'Deliver revised work'
                          : 'Deliver work',
                      Icons.upload_file_outlined,
                      () => _deliver(order),
                    ),
                  if (asBuyer && order.status == OrderStatus.delivered) ...[
                    _action(
                      'Accept delivery',
                      Icons.task_alt_rounded,
                      () async {
                        if (await _confirm(
                          'Accept this delivery?',
                          'The order will complete and escrow will be '
                              'released to ${order.sellerName}.',
                          'Accept',
                        )) {
                          await _run(
                            () => _repo.acceptDelivery(order),
                            'Order completed. Thank you!',
                          );
                        }
                      },
                    ),
                    if (canRequestRevision(
                      status: order.status,
                      revisionsUsed: order.revisionsUsed,
                      revisionsAllowed: order.revisionsAllowed,
                    ))
                      _action(
                        'Request revision '
                        '(${order.revisionsAllowed - order.revisionsUsed} left)',
                        Icons.replay_rounded,
                        () async {
                          final note = await _promptText(
                            title: 'Request a revision',
                            hint: 'What should the seller change?',
                            confirmLabel: 'Send request',
                          );
                          if (note != null) {
                            await _run(
                              () => _repo.requestRevision(order, note),
                              'Revision requested.',
                            );
                          }
                        },
                        outline: true,
                      ),
                  ],
                  if (autoEligible && (asSeller || isAdmin))
                    _action(
                      'Auto-complete order',
                      Icons.schedule_rounded,
                      () => _run(
                        () => _repo.autoCompleteOrder(order),
                        'Order auto-completed.',
                      ),
                      outline: true,
                    ),
                  if ((asBuyer || asSeller) &&
                      canTransitionOrder(
                        order.status,
                        OrderStatus.disputed,
                        asBuyer ? OrderActor.buyer : OrderActor.seller,
                      ))
                    _action('Open a dispute', Icons.gavel_outlined, () async {
                      final reason = await _promptText(
                        title: 'Open a dispute',
                        hint: 'Describe the problem for the admin',
                        confirmLabel: 'Open dispute',
                      );
                      if (reason != null) {
                        await _run(
                          () => _repo.openDispute(order, reason),
                          'Dispute opened. Escrow is frozen.',
                        );
                      }
                    }, outline: true),
                  if ((asBuyer || asSeller) &&
                      canTransitionOrder(
                        order.status,
                        OrderStatus.cancelled,
                        asBuyer ? OrderActor.buyer : OrderActor.seller,
                      ))
                    _action('Cancel order', Icons.cancel_outlined, () async {
                      if (await _confirm(
                        'Cancel this order?',
                        order.paymentStatus == OrderPaymentStatus.funded
                            ? 'Funded escrow will be marked for refund to the buyer.'
                            : 'This order will be cancelled.',
                        'Cancel order',
                      )) {
                        await _run(
                          () => _repo.cancelOrder(order),
                          'Order cancelled.',
                        );
                      }
                    }, outline: true),
                  if (isAdmin &&
                      order.status == OrderStatus.pendingVerification) ...[
                    _action(
                      'Admin: verify payment (TID ${order.tid})',
                      Icons.verified_outlined,
                      () => _run(
                        () => _repo.adminVerifyPayment(order),
                        'Escrow funded. Order started.',
                      ),
                    ),
                    _action(
                      'Admin: reject payment',
                      Icons.money_off_outlined,
                      () async {
                        final note = await _promptText(
                          title: 'Reject this payment?',
                          hint: 'Reason shown to the buyer',
                          confirmLabel: 'Reject payment',
                        );
                        if (note != null) {
                          await _run(
                            () => _repo.adminRejectPayment(order, note),
                            'Payment rejected. Buyer can pay again.',
                          );
                        }
                      },
                      outline: true,
                    ),
                  ],
                  if (isAdmin && order.status == OrderStatus.disputed) ...[
                    _action(
                      'Admin: complete order (pay seller)',
                      Icons.task_alt_rounded,
                      () async {
                        final note = await _promptText(
                          title: 'Resolve for the seller',
                          hint: 'Decision note',
                          confirmLabel: 'Complete order',
                        );
                        if (note != null) {
                          await _run(
                            () => _repo.adminResolveDispute(
                              order,
                              refundBuyer: false,
                              note: note,
                            ),
                            'Dispute resolved. Order completed.',
                          );
                        }
                      },
                    ),
                    _action(
                      'Admin: refund buyer',
                      Icons.replay_circle_filled_outlined,
                      () async {
                        final note = await _promptText(
                          title: 'Refund the buyer',
                          hint: 'Decision note',
                          confirmLabel: 'Refund buyer',
                        );
                        if (note != null) {
                          await _run(
                            () => _repo.adminResolveDispute(
                              order,
                              refundBuyer: true,
                              note: note,
                            ),
                            'Dispute resolved. Buyer will be refunded.',
                          );
                        }
                      },
                      outline: true,
                    ),
                  ],
                  if (isAdmin &&
                      order.status == OrderStatus.completed &&
                      order.paymentStatus == OrderPaymentStatus.funded)
                    _action(
                      'Admin: release escrow to seller',
                      Icons.payments_outlined,
                      () => _run(
                        () => _repo.adminReleasePayment(order),
                        'Escrow marked as released.',
                      ),
                    ),
                  if (asBuyer || asSeller)
                    _action(
                      asBuyer ? 'Message seller' : 'Message buyer',
                      Icons.chat_bubble_outline_rounded,
                      () => _contactOther(order, asBuyer),
                      outline: true,
                    ),
                  if (order.isTerminal)
                    secondary(
                      'This order is ${orderStatusLabel(order.status).toLowerCase()}.',
                    ),
                ],
              ),
            ),

            // Buyer review after completion
            if (asBuyer && order.status == OrderStatus.completed)
              _reviewCard(order, store),

            // Timeline
            sectionHeader('Order timeline'),
            TCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (order.timeline.isEmpty)
                    secondary('No timeline events yet.')
                  else
                    for (var i = 0; i < order.timeline.length; i++)
                      _timelineRow(
                        order.timeline[i],
                        last: i == order.timeline.length - 1,
                      ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _paymentCard(MarketplaceOrder order) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionHeader('Fund escrow'),
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              secondary(
                'Send ${formatPkr(order.total)} by JazzCash or Easypaisa to '
                'the Talaash escrow number below, then submit the '
                'Transaction ID (TID) from your receipt. The seller starts '
                'only after an admin verifies your payment.',
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Pal.lilac,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _row('Amount', formatPkr(order.total), bold: true),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Number: $manualPaymentNumberDisplay',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy number',
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          onPressed: () async {
                            await Clipboard.setData(
                              const ClipboardData(text: manualPaymentNumber),
                            );
                            if (mounted) toast(context, 'Number copied');
                          },
                        ),
                      ],
                    ),
                    _row('Account title', manualPaymentAccountTitle),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [
                  for (final e in manualPaymentMethods.entries)
                    ChoiceChip(
                      label: Text(e.value),
                      selected: _method == e.key,
                      onSelected: (_) => setState(() => _method = e.key),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TInput(
                'Your JazzCash/Easypaisa number',
                controller: _payerNumber,
                keyboardType: TextInputType.phone,
                hint: '03XX-XXXXXXX',
                icon: Icons.phone_outlined,
              ),
              TInput(
                'Transaction ID (TID)',
                controller: _tid,
                hint: 'From your payment receipt',
                icon: Icons.receipt_outlined,
              ),
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () async {
                        try {
                          final file = await pickPhoto(
                            source: ImageSource.gallery,
                            maxWidth: 1200,
                            imageQuality: 75,
                          );
                          if (file == null || !mounted) return;
                          final bytes = await file.readAsBytes();
                          if (!mounted) return;
                          setState(() {
                            _screenshotBytes = bytes;
                            _screenshotName = file.name;
                          });
                        } catch (_) {
                          if (mounted) {
                            toast(
                              context,
                              'Could not select that image. Please try another one.',
                            );
                          }
                        }
                      },
                icon: const Icon(Icons.image_outlined),
                label: Text(
                  _screenshotName ?? 'Add payment screenshot (optional)',
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: TButton(
                  _busy ? 'Submitting…' : 'Submit payment for verification',
                  icon: Icons.verified_outlined,
                  onTap: _busy ? () {} : () => _submitPayment(order),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _reviewCard(MarketplaceOrder order, TalaashStore store) {
    return StreamBuilder<List<OrderReview>>(
      stream: _repo.watchSellerReviews(order.sellerId),
      builder: (context, snap) {
        final mine = (snap.data ?? const <OrderReview>[])
            .where((r) => r.orderId == order.id && r.reviewerId == store.uid)
            .firstOrNull;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sectionHeader('Your review'),
            TCard(
              child: mine != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ratingStars(mine.rating.toDouble(), size: 20),
                        const SizedBox(height: 8),
                        secondary(mine.text),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        secondary(
                          'Rate ${order.sellerName} for this order. Your review is public.',
                        ),
                        const SizedBox(height: 14),
                        _starRow(
                          'Overall rating',
                          _rating,
                          (v) => setState(() => _rating = v),
                        ),
                        _starRow(
                          'Seller communication',
                          _communication,
                          (v) => setState(() => _communication = v),
                        ),
                        _starRow(
                          'Service as described',
                          _service,
                          (v) => setState(() => _service = v),
                        ),
                        _starRow(
                          'Recommend to a friend',
                          _recommend,
                          (v) => setState(() => _recommend = v),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _reviewText,
                          maxLines: 4,
                          maxLength: 500,
                          decoration: const InputDecoration(
                            hintText: 'How was working with this seller?',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TButton(
                          _busy ? 'Submitting…' : 'Submit review',
                          icon: Icons.star_outline_rounded,
                          onTap: _busy
                              ? () {}
                              : () => _run(
                                  () => _repo.submitOrderReview(
                                    order,
                                    reviewerName: store.name,
                                    rating: _rating,
                                    communication: _communication,
                                    serviceAsDescribed: _service,
                                    recommend: _recommend,
                                    text: _reviewText.text,
                                  ),
                                  'Review submitted. Thank you!',
                                ),
                        ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _starRow(String label, int value, ValueChanged<int> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          for (var i = 1; i <= 5; i++)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(
                i <= value ? Icons.star_rounded : Icons.star_border_rounded,
                color: const Color(0xFFE3A008),
              ),
              onPressed: () => onChanged(i),
            ),
        ],
      ),
    );
  }

  Widget _action(
    String label,
    IconData icon,
    VoidCallback onTap, {
    bool outline = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TButton(
      label,
      icon: icon,
      outline: outline,
      onTap: _busy ? () {} : onTap,
    ),
  );

  Widget _timelineRow(OrderEvent event, {required bool last}) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(top: 3),
                decoration: const BoxDecoration(
                  color: Pal.olive,
                  shape: BoxShape.circle,
                ),
              ),
              if (!last) Expanded(child: Container(width: 2, color: Pal.line)),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    orderStatusLabel(event.status),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  if (event.note.isNotEmpty) secondary(event.note),
                  if (event.at != null)
                    Text(
                      _dateLabel(event.at),
                      style: const TextStyle(fontSize: 12, color: Pal.muted),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}
