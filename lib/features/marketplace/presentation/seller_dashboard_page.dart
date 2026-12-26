import 'package:flutter/material.dart';

import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/media.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../data/marketplace_repository.dart';
import '../domain/marketplace_logic.dart';
import 'marketplace_widgets.dart';

/// Seller dashboard: real earnings from completed/released orders,
/// escrow in progress, orders needing action and my gigs. Every
/// number is computed from actual order/review documents.
class MarketplaceSellerDashboardPage extends StatefulWidget {
  const MarketplaceSellerDashboardPage({super.key});
  @override
  State<MarketplaceSellerDashboardPage> createState() =>
      _MarketplaceSellerDashboardPageState();
}

class _MarketplaceSellerDashboardPageState
    extends State<MarketplaceSellerDashboardPage> {
  final _repo = MarketplaceRepository();

  Future<void> _toggleActive(MarketplaceGig gig) async {
    try {
      await _repo.setGigActive(gig.id, !gig.isActive);
      if (mounted) {
        toast(context, gig.isActive ? 'Gig paused' : 'Gig is live again');
      }
    } on MarketplaceException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = TalaashScope.of(context);
    final uid = store.uid ?? '';
    return TPage(
      title: 'Seller dashboard',
      subtitle: 'Your gigs, orders and escrow earnings.',
      tag: 'MARKETPLACE / SELLER',
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: () => Nav.go(context, 'marketplace_create_gig'),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Create a gig'),
            ),
            OutlinedButton.icon(
              onPressed: () => Nav.go(context, 'marketplace_briefs'),
              icon: const Icon(Icons.assignment_outlined, size: 18),
              label: const Text('Buyer briefs'),
            ),
            OutlinedButton.icon(
              onPressed: () => Nav.go(context, 'marketplace'),
              icon: const Icon(Icons.storefront_outlined, size: 18),
              label: const Text('View marketplace'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        StreamBuilder<List<MarketplaceOrder>>(
          stream: _repo.watchSellingOrders(uid),
          builder: (context, orderSnap) {
            if (orderSnap.hasError) {
              return marketplaceStreamError(orderSnap.error);
            }
            if (!orderSnap.hasData) return const SkeletonList();
            final orders = orderSnap.data!;
            final earnings = sellerEarnings(orders, uid);
            final needsAction = orders
                .where(
                  (o) =>
                      o.status == OrderStatus.inProgress ||
                      o.status == OrderStatus.revisionRequested ||
                      o.status == OrderStatus.disputed,
                )
                .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth > 560 ? 4 : 2;
                    final tiles = [
                      (
                        'Earned',
                        formatPkr(earnings.earned),
                        Icons.payments_outlined,
                      ),
                      (
                        'In escrow',
                        formatPkr(earnings.inEscrow),
                        Icons.lock_outline_rounded,
                      ),
                      (
                        'Awaiting payment',
                        formatPkr(earnings.awaitingPayment),
                        Icons.hourglass_empty_rounded,
                      ),
                      (
                        'Completed orders',
                        '${earnings.completedOrders}',
                        Icons.task_alt_rounded,
                      ),
                    ];
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 2,
                        mainAxisExtent: 132,
                      ),
                      itemCount: tiles.length,
                      itemBuilder: (context, i) => TCard(
                        padding: 16,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(tiles[i].$3, color: Pal.tealDeep),
                            const SizedBox(height: 10),
                            Text(
                              tiles[i].$2,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              tiles[i].$1,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Pal.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                StreamBuilder<List<OrderReview>>(
                  stream: _repo.watchSellerReviews(uid),
                  builder: (context, reviewSnap) {
                    final aggregate = aggregateReviews(
                      reviewSnap.data ?? const [],
                    );
                    return TCard(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.star_outline_rounded,
                            color: Color(0xFFE3A008),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: aggregate.hasReviews
                                ? Text(
                                    'Seller rating ${aggregate.average.toStringAsFixed(1)} '
                                    'from ${aggregate.count} real review${aggregate.count == 1 ? '' : 's'}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  )
                                : const Text(
                                    'No reviews yet. Complete an order to earn your first review.',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                sectionHeader('Orders needing action (${needsAction.length})'),
                if (needsAction.isEmpty)
                  TCard(
                    child: secondary(
                      orders.isEmpty
                          ? 'No sales yet. Create a gig or send offers on buyer briefs to get your first order.'
                          : 'Nothing waiting on you right now.',
                    ),
                  )
                else
                  for (final o in needsAction)
                    MarketplaceOrderTile(order: o, asSeller: true),
                sectionHeader(
                  'All selling orders (${orders.length})',
                  'Open list',
                  () => Nav.go(context, 'marketplace_orders'),
                ),
                if (orders.isEmpty)
                  TCard(
                    child: secondary('Orders from buyers will appear here.'),
                  )
                else
                  for (final o in orders.take(5))
                    MarketplaceOrderTile(order: o, asSeller: true),
              ],
            );
          },
        ),
        sectionHeader('My gigs'),
        StreamBuilder<List<MarketplaceGig>>(
          stream: _repo.watchMyGigs(uid),
          builder: (context, gigSnap) {
            if (gigSnap.hasError) return marketplaceStreamError(gigSnap.error);
            if (!gigSnap.hasData) return const SkeletonList(count: 1);
            final gigs = gigSnap.data!;
            if (gigs.isEmpty) {
              return EmptyState(
                icon: Icons.storefront_outlined,
                title: 'No gigs yet',
                message:
                    'Create your first gig with Basic, Standard and Premium packages.',
                ctaLabel: 'Create a gig',
                onCta: () => Nav.go(context, 'marketplace_create_gig'),
              );
            }
            return Column(
              children: [
                for (final gig in gigs)
                  TCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 92,
                          child: NetworkCover(
                            category: gig.category,
                            height: 68,
                            radius: 12,
                            imageUrl: gig.galleryUrls.isEmpty
                                ? gig.imageUrl
                                : gig.galleryUrls.first,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                gig.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              secondary(
                                'From ${formatPkr(gig.fromPriceValue)} · '
                                '${gig.isActive ? 'Live' : 'Paused'}'
                                '${gig.views > 0 ? ' · ${gig.views} views' : ''}'
                                '${gig.savesCount > 0 ? ' · ${gig.savesCount} saves' : ''}',
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                children: [
                                  OutlinedButton(
                                    onPressed: () => Nav.open(
                                      context,
                                      'marketplace_gig',
                                      gig.id,
                                    ),
                                    child: const Text('View'),
                                  ),
                                  OutlinedButton(
                                    onPressed: () => _toggleActive(gig),
                                    child: Text(
                                      gig.isActive ? 'Pause' : 'Activate',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
