import 'package:flutter/material.dart';

import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../data/marketplace_repository.dart';
import '../domain/marketplace_logic.dart';
import 'marketplace_widgets.dart';

/// My orders: Buying / Selling tabs, plus an admin queue tab
/// (payment verification + disputes) for admin accounts.
class MarketplaceOrdersPage extends StatefulWidget {
  const MarketplaceOrdersPage({super.key});
  @override
  State<MarketplaceOrdersPage> createState() => _MarketplaceOrdersPageState();
}

class _MarketplaceOrdersPageState extends State<MarketplaceOrdersPage> {
  final _repo = MarketplaceRepository();
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final store = TalaashScope.of(context);
    final uid = store.uid ?? '';
    final isAdmin = store.role == 'admin';
    final tabs = ['Buying', 'Selling', if (isAdmin) 'Admin queue'];
    if (_tab >= tabs.length) _tab = 0;
    final stream = switch (_tab) {
      0 => _repo.watchBuyingOrders(uid),
      1 => _repo.watchSellingOrders(uid),
      _ => _repo.watchAdminOrderQueue(),
    };
    return TPage(
      title: 'My orders',
      subtitle: 'Escrow orders you placed and orders buyers placed with you.',
      tag: 'MARKETPLACE / ORDERS',
      children: [
        Wrap(
          spacing: 7,
          runSpacing: 6,
          children: [
            for (var i = 0; i < tabs.length; i++)
              ChoiceChip(
                label: Text(tabs[i]),
                selected: _tab == i,
                onSelected: (_) => setState(() => _tab = i),
              ),
          ],
        ),
        const SizedBox(height: 16),
        StreamBuilder<List<MarketplaceOrder>>(
          stream: stream,
          builder: (context, snap) {
            if (snap.hasError) return marketplaceStreamError(snap.error);
            if (!snap.hasData) return const SkeletonList();
            final orders = snap.data!;
            if (orders.isEmpty) {
              return EmptyState(
                icon: Icons.receipt_long_outlined,
                title: switch (_tab) {
                  0 => 'No orders placed yet',
                  1 => 'No sales yet',
                  _ => 'Admin queue is clear',
                },
                message: switch (_tab) {
                  0 =>
                    'Browse the marketplace and order a package. Payment stays in escrow until you accept the delivery.',
                  1 =>
                    'When a buyer orders one of your gigs, it will appear here with its delivery countdown.',
                  _ =>
                    'No payments waiting for verification and no open disputes.',
                },
                ctaLabel: _tab == 0 ? 'Browse marketplace' : 'Create a gig',
                onCta: () => Nav.go(
                  context,
                  _tab == 0 ? 'marketplace' : 'marketplace_create_gig',
                ),
              );
            }
            final active = orders.where((o) => !o.isTerminal).toList();
            final done = orders.where((o) => o.isTerminal).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (active.isNotEmpty) ...[
                  sectionHeader('Active (${active.length})'),
                  for (final o in active)
                    MarketplaceOrderTile(order: o, asSeller: _tab == 1),
                ],
                if (done.isNotEmpty) ...[
                  sectionHeader('Finished (${done.length})'),
                  for (final o in done)
                    MarketplaceOrderTile(order: o, asSeller: _tab == 1),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
