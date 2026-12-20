import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../domain/gig_filter.dart';
import '../../ai/smart_helper.dart';
import '../../../core/theme.dart';

/// Discover gigs with search, category + budget filters and sorting.
class DiscoverGigsPage extends StatefulWidget {
  const DiscoverGigsPage({super.key});
  @override
  State<DiscoverGigsPage> createState() => _DiscoverGigsPageState();
}

class _DiscoverGigsPageState extends State<DiscoverGigsPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setQuery(String value) {
    _search.text = value;
    _search.selection = TextSelection.collapsed(offset: value.length);
    setState(() => _query = value);
  }
  int? _maxPrice;
  GigSort _sort = GigSort.newest;

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    // Own gigs are managed in My Gigs — never listed for discovery.
    final discoverable = s.gigs.where((g) => g.ownerId != s.uid).toList();
    final visible = filterGigs(discoverable,
        query: _query, category: s.category, maxPrice: _maxPrice, sort: _sort);
    return TPage(
      title: 'Find work that fits you.',
      subtitle: 'Explore services and student-first opportunities.',
      tag: 'STUDENT / GIGS',
      children: [
        TCard(
          child: TextField(
            controller: _search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Search gigs by title, skill or seller',
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.clear),
                      onPressed: () => _setQuery(''),
                    ),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Wrap(spacing: 7, runSpacing: 6, children: [
          const Padding(
            padding: EdgeInsets.only(top: 7),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.auto_awesome, size: 15, color: Pal.olive),
              SizedBox(width: 5),
              Text('Smart search:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ]),
          ),
          for (final suggestion in SmartHelper.searchSuggestions(_query))
            ActionChip(
              label: Text(suggestion),
              onPressed: () => _setQuery(suggestion),
            ),
        ]),
        const SizedBox(height: 12),
        categoryChips(context),
        const SizedBox(height: 12),
        Wrap(spacing: 7, runSpacing: 6, children: [
          for (final option in <(String, int?)>[
            ('Any budget', null),
            ('Under PKR 5,000', 5000),
            ('Under PKR 20,000', 20000),
            ('Under PKR 50,000', 50000),
          ])
            ChoiceChip(
              label: Text(option.$1),
              selected: _maxPrice == option.$2,
              onSelected: (_) => setState(() => _maxPrice = option.$2),
            ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          const Text('Sort:', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(width: 10),
          DropdownButton<GigSort>(
            value: _sort,
            items: const [
              DropdownMenuItem(value: GigSort.newest, child: Text('Newest first')),
              DropdownMenuItem(value: GigSort.priceLow, child: Text('Price: low to high')),
              DropdownMenuItem(value: GigSort.priceHigh, child: Text('Price: high to low')),
            ],
            onChanged: (v) => setState(() => _sort = v ?? GigSort.newest),
          ),
        ]),
        if (s.skills.trim().isNotEmpty && discoverable.isNotEmpty) ...[
          sectionHeader('Smart matches for your skills'),
          TCard(color: Pal.lilac, child: secondary(
              'On-device matching against your profile skills (${s.skills}). Transparent and rule-based — no data leaves your phone.')),
          for (final entry in (discoverable
                  .map((g) => (gig: g, match: SmartHelper.matchScore(
                      gigText: '${g.title} ${g.category} ${g.description}', skills: s.skills)))
                  .where((e) => e.match.score > 0)
                  .toList()
                ..sort((a, b) => b.match.score.compareTo(a.match.score)))
              .take(3)) ...[
            Row(children: [
              tag('${entry.match.score}% match'),
              const SizedBox(width: 7),
              Expanded(child: Text(entry.match.matched.join(', '),
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
            ]),
            const SizedBox(height: 7),
            gigTile(context, entry.gig),
          ],
        ],
        sectionHeader('${visible.length} services available'),
        if (s.loading && s.gigs.isEmpty) const SkeletonList(),
        for (final g in visible) gigTile(context, g),
        if (!s.loading && visible.isEmpty)
          EmptyState(
            icon: Icons.search_off_rounded,
            title: discoverable.isEmpty ? 'No gigs yet' : 'No gigs match',
            message: discoverable.isEmpty
                ? 'When students publish gigs, they will appear here. You can also publish your own below.'
                : 'Try another keyword, category or a wider budget.',
            ctaLabel: 'Clear filters',
            onCta: () {
              _setQuery('');
              setState(() => _maxPrice = null);
              s.category = 'All';
              s.refresh();
            },
          ),
        TButton('Create your own gig', icon: Icons.add, onTap: () => Nav.go(context, 'create_gig')),
      ],
    );
  }
}
