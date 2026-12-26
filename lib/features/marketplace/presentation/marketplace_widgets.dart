import 'package:flutter/material.dart';

import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/media.dart';
import '../../../shared/widgets/pieces.dart';
import '../domain/marketplace_logic.dart';

/// Member profile for a seller uid, when the store has it loaded.
TMember? memberFor(TalaashStore store, String uid) {
  for (final m in store.members) {
    if (m.uid == uid) return m;
  }
  return null;
}

/// Real rating line: stars + average + count from actual reviews,
/// or an honest "No reviews yet" — never an invented score.
Widget ratingLine(RatingAggregate aggregate, {double size = 14}) {
  if (!aggregate.hasReviews) {
    return Text(
      'No reviews yet',
      style: TextStyle(fontSize: size - 1, color: Pal.muted),
    );
  }
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(Icons.star_rounded, size: 16, color: Color(0xFFE3A008)),
      const SizedBox(width: 3),
      Text(
        '${aggregate.average.toStringAsFixed(1)} (${aggregate.count})',
        style: TextStyle(fontSize: size, fontWeight: FontWeight.w800),
      ),
    ],
  );
}

Widget orderStatusChip(String status) {
  final color = switch (status) {
    OrderStatus.completed => Pal.olive,
    OrderStatus.disputed ||
    OrderStatus.cancelled ||
    OrderStatus.refunded => Colors.redAccent,
    OrderStatus.delivered => Pal.tealDeep,
    OrderStatus.pendingPayment || OrderStatus.pendingVerification => Pal.gold,
    _ => Pal.plumSoft,
  };
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      orderStatusLabel(status),
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: color,
      ),
    ),
  );
}

/// Fiverr-style gig card: cover, heart-save, seller, real rating,
/// "From PKR X" (cheapest package).
class MarketplaceGigCard extends StatelessWidget {
  const MarketplaceGigCard({
    super.key,
    required this.gig,
    required this.aggregate,
    required this.saved,
    required this.onToggleSave,
  });

  final MarketplaceGig gig;
  final RatingAggregate aggregate;
  final bool saved;
  final VoidCallback onToggleSave;

  @override
  Widget build(BuildContext context) {
    final store = TalaashScope.of(context);
    final seller = memberFor(store, gig.sellerId);
    final sellerName = gig.sellerName.isNotEmpty
        ? gig.sellerName
        : (seller?.name ?? 'Seller');
    return InkWell(
      onTap: () => Nav.open(context, 'marketplace_gig', gig.id),
      borderRadius: BorderRadius.circular(22),
      child: TCard(
        padding: 14,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                NetworkCover(
                  category: gig.category,
                  height: 150,
                  imageUrl: gig.galleryUrls.isEmpty
                      ? gig.imageUrl
                      : gig.galleryUrls.first,
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: Colors.white.withValues(alpha: .92),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: saved ? 'Remove from saved' : 'Save gig',
                      icon: Icon(
                        saved
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: saved ? Colors.redAccent : Pal.plumDeep,
                        size: 20,
                      ),
                      onPressed: onToggleSave,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                avatar(sellerName, radius: 14, photoUrl: seller?.photoUrl),
                const SizedBox(width: 8),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          sellerName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      if (seller?.verified ?? false) ...[
                        const SizedBox(width: 4),
                        verifiedTick(size: 14),
                      ],
                    ],
                  ),
                ),
                tag(gig.subcategory.isEmpty ? gig.category : gig.subcategory),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              gig.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                ratingLine(aggregate),
                const Spacer(),
                Text(
                  'From ${formatPkr(gig.fromPriceValue)}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Pal.tealDeep,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One order row (buying / selling / admin lists).
class MarketplaceOrderTile extends StatelessWidget {
  const MarketplaceOrderTile({
    super.key,
    required this.order,
    this.asSeller = false,
  });

  final MarketplaceOrder order;
  final bool asSeller;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return InkWell(
      onTap: () => Nav.open(context, 'marketplace_order', order.id),
      borderRadius: BorderRadius.circular(22),
      child: TCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: tTitle(order.gigTitle, size: 16)),
                orderStatusChip(order.status),
              ],
            ),
            const SizedBox(height: 6),
            secondary(
              '${asSeller ? 'Buyer' : 'Seller'}: '
              '${asSeller ? order.buyerName : order.sellerName} · '
              '${order.packageName} · ${formatPkr(order.total)} · '
              '${orderPaymentLabel(order.paymentStatus)}',
            ),
            if (order.isActive && order.dueAt != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    isLate(dueAt: order.dueAt, now: now)
                        ? Icons.timer_off_outlined
                        : Icons.timer_outlined,
                    size: 16,
                    color: isLate(dueAt: order.dueAt, now: now)
                        ? Colors.redAccent
                        : Pal.tealDeep,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    formatCountdown(dueAt: order.dueAt, now: now),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Empty / error / loading helpers shared by marketplace screens.
Widget marketplaceStreamError(Object? error) => TCard(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      tTitle('Could not load', size: 17),
      const SizedBox(height: 6),
      secondary('Check your connection and try again. ($error)'),
    ],
  ),
);
