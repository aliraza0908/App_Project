import 'package:flutter/material.dart';

import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../data/marketplace_repository.dart';
import '../domain/marketplace_logic.dart';
import 'marketplace_widgets.dart';

/// Fiverr-style marketplace browse: real gigs from Firestore, category
/// + subcategory filters, search and sorting. Ratings on cards come
/// from real review documents only.
class MarketplacePage extends StatefulWidget {
  const MarketplacePage({super.key});
  @override
  State<MarketplacePage> createState() => _MarketplacePageState();
}

class _MarketplacePageState extends State<MarketplacePage> {
  final _repo = MarketplaceRepository();
  final _search = TextEditingController();
  String _query = '';
  String _category = 'All';
  String _subcategory = '';
  MarketplaceSort _sort = MarketplaceSort.newest;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _toggleSave(MarketplaceGig gig, bool saved) async {
    try {
      await _repo.setGigSaved(gig, !saved);
    } on MarketplaceException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = TalaashScope.of(context);
    final uid = store.uid ?? '';
    return TPage(
      title: 'Marketplace',
      subtitle:
          'Order services from verified student sellers. '
          'Payment stays in escrow until you accept the delivery.',
      tag: 'MARKETPLACE / GIGS',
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
              onPressed: () => Nav.go(context, 'marketplace_orders'),
              icon: const Icon(Icons.receipt_long_outlined, size: 18),
              label: const Text('My orders'),
            ),
            OutlinedButton.icon(
              onPressed: () => Nav.go(context, 'marketplace_seller'),
              icon: const Icon(Icons.storefront_outlined, size: 18),
              label: const Text('Seller dashboard'),
            ),
            OutlinedButton.icon(
              onPressed: () => Nav.go(context, 'marketplace_briefs'),
              icon: const Icon(Icons.assignment_outlined, size: 18),
              label: const Text('Buyer briefs'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TCard(
          child: TextField(
            controller: _search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Search gigs, skills or sellers',
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() {
                        _search.clear();
                        _query = '';
                      }),
                    ),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Wrap(
          spacing: 7,
          runSpacing: 6,
          children: [
            for (final c in ['All', ...marketplaceCategories])
              ChoiceChip(
                label: Text(c),
                selected: _category == c,
                onSelected: (_) => setState(() {
                  _category = c;
                  _subcategory = '';
                }),
              ),
          ],
        ),
        if (_category != 'All') ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: const Text('All subcategories'),
                selected: _subcategory.isEmpty,
                onSelected: (_) => setState(() => _subcategory = ''),
              ),
              for (final sub in subcategoriesFor(_category))
                ChoiceChip(
                  label: Text(sub),
                  selected: _subcategory == sub,
                  onSelected: (_) => setState(() => _subcategory = sub),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            const Text('Sort:', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(width: 10),
            DropdownButton<MarketplaceSort>(
              value: _sort,
              items: [
                for (final s in MarketplaceSort.values)
                  DropdownMenuItem(value: s, child: Text(s.label)),
              ],
              onChanged: (v) =>
                  setState(() => _sort = v ?? MarketplaceSort.newest),
            ),
          ],
        ),
        StreamBuilder<List<MarketplaceGig>>(
          stream: _repo.watchGigs(),
          builder: (context, gigSnap) {
            if (gigSnap.hasError) return marketplaceStreamError(gigSnap.error);
            if (!gigSnap.hasData) return const SkeletonList();
            final gigs = gigSnap.data!;
            return StreamBuilder<List<OrderReview>>(
              stream: _repo.watchReviews(),
              builder: (context, reviewSnap) {
                final reviews = reviewSnap.data ?? const <OrderReview>[];
                final aggregates = <String, RatingAggregate>{
                  for (final g in gigs)
                    g.id: aggregateReviews(
                      reviews.where((r) => r.gigId == g.id),
                    ),
                };
                final visible = filterMarketplaceGigs(
                  gigs,
                  query: _query,
                  category: _category,
                  subcategory: _subcategory,
                  sort: _sort,
                  aggregates: aggregates,
                );
                return StreamBuilder<Set<String>>(
                  stream: uid.isEmpty
                      ? Stream.value(const <String>{})
                      : _repo.watchSavedGigIds(uid),
                  builder: (context, savedSnap) {
                    final saved = savedSnap.data ?? const <String>{};
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        sectionHeader(
                          visible.length == 1
                              ? '1 gig available'
                              : '${visible.length} gigs available',
                        ),
                        if (visible.isEmpty)
                          EmptyState(
                            icon: Icons.storefront_outlined,
                            title: gigs.isEmpty
                                ? 'No gigs yet'
                                : 'No gigs match',
                            message: gigs.isEmpty
                                ? 'Be the first seller: create a gig and it will appear here for buyers.'
                                : 'Try another keyword, category or subcategory.',
                            ctaLabel: 'Create a gig',
                            onCta: () =>
                                Nav.go(context, 'marketplace_create_gig'),
                          )
                        else
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final columns = constraints.maxWidth > 760
                                  ? 3
                                  : constraints.maxWidth > 480
                                  ? 2
                                  : 1;
                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: columns,
                                      crossAxisSpacing: 14,
                                      mainAxisSpacing: 2,
                                      mainAxisExtent: 360,
                                    ),
                                itemCount: visible.length,
                                itemBuilder: (context, i) {
                                  final gig = visible[i];
                                  return MarketplaceGigCard(
                                    gig: gig,
                                    aggregate:
                                        aggregates[gig.id] ??
                                        RatingAggregate.empty,
                                    saved: saved.contains(gig.id),
                                    onToggleSave: () => _toggleSave(
                                      gig,
                                      saved.contains(gig.id),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        const SizedBox(height: 8),
                        TCard(
                          color: Pal.lilac,
                          child: secondary(
                            'How ordering works: choose a package, answer the '
                            'seller\'s requirements, then fund escrow by '
                            'JazzCash/Easypaisa. The seller starts only after '
                            'your payment is verified, and money is released '
                            'after you accept the delivery.',
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }
}
