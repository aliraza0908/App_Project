import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/feed_guard.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../retention/presentation/retention_cards.dart';
import '../domain/linkedin_profile.dart';

/// Community feed with search and filters. Filters run on real
/// post data only: kind, saved state, and the author's role
/// (stored on the post, else the author's live profile role —
/// unknown-role posts appear under All, never guessed).
class ExploreFeedPage extends StatefulWidget {
  const ExploreFeedPage({super.key});
  @override
  State<ExploreFeedPage> createState() => _ExploreFeedPageState();
}

class _ExploreFeedPageState extends State<ExploreFeedPage> {
  final _search = TextEditingController();
  FeedFilter _filter = FeedFilter.all;
  FeedSort _sort = FeedSort.top;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final connectedUids = <String>{
      for (final m in s.members)
        if (m.connected && m.uid != null) m.uid!,
    };
    final now = DateTime.now();
    final base = s.posts
        .where((p) => !s.onlySavedFeed || p.saved)
        .where((p) => p.docId == null || !s.hiddenPostIds.contains(p.docId))
        .where(
          (p) =>
              p.scheduledAt == null ||
              !p.scheduledAt!.isAfter(now) ||
              s.isOwnPost(p),
        )
        .where(
          (p) =>
              p.audience != 'connections' ||
              s.isOwnPost(p) ||
              connectedUids.contains(p.ownerId),
        )
        .toList();
    final visible = base
        .where((p) => feedPostMatches(
              author: p.author,
              text: p.text,
              kind: p.kind,
              saved: p.saved,
              authorRole: s.postAuthorRole(p),
              filter: _filter,
              query: _search.text,
            ))
        .toList();
    final searching =
        _search.text.trim().isNotEmpty || _filter != FeedFilter.all;
    final sorted = sortFeedPosts(visible, _sort);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) s.recordPostImpressions(sorted);
    });
    return TPage(
      title: 'Explore feed',
      subtitle: 'Discover what the Talaash community is building.',
      tag: 'COMMUNITY / FEED',
      children: [
        TButton(
          'Create a post',
          icon: Icons.edit_square,
          onTap: () => Nav.go(context, 'create_post'),
        ),
        space,
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search posts or people',
            prefixIcon: const Icon(Icons.search_rounded, color: Pal.tealDeep),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(_search.clear),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final f in FeedFilter.values)
              ChoiceChip(
                label: Text(f.label),
                selected: _filter == f,
                onSelected: (_) => setState(() => _filter = f),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              'Sort by:',
              style: TextStyle(
                color: context.mutedColor,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 6),
            DropdownButton<FeedSort>(
              value: _sort,
              underline: const SizedBox.shrink(),
              items: const [
                DropdownMenuItem(value: FeedSort.top, child: Text('Top')),
                DropdownMenuItem(
                  value: FeedSort.recent,
                  child: Text('Recent'),
                ),
              ],
              onChanged: (value) =>
                  setState(() => _sort = value ?? FeedSort.top),
            ),
          ],
        ),
        space,
        if (s.loading && s.posts.isEmpty) const SkeletonList(),
        for (final p in sorted) ...[
          postTile(context, p),
          FeedReasonChips(post: p),
        ],
        if (!s.loading && s.posts.isEmpty)
          EmptyState(
            icon: Icons.dynamic_feed_outlined,
            title: 'No posts yet',
            message: 'Share the first update with the Talaash community.',
            ctaLabel: 'Create a post',
            onCta: () => Nav.go(context, 'create_post'),
          ),
        if (!s.loading && s.posts.isNotEmpty && base.isEmpty)
          EmptyState(
            icon: Icons.bookmark_border_rounded,
            title: 'No saved posts in your feed',
            message:
                'Your feed is filtered to bookmarked posts only. Bookmark a post, or turn the filter off in Settings.',
            ctaLabel: 'Open settings',
            onCta: () => Nav.go(context, 'settings'),
          ),
        if (!s.loading && base.isNotEmpty && visible.isEmpty)
          EmptyState(
            icon: Icons.search_off_outlined,
            title: 'No posts match',
            message: searching
                ? 'Nothing matches "${_search.text.trim()}" under ${_filter.label}. Try a different search or filter.'
                : 'No posts under ${_filter.label} yet.',
            ctaLabel: 'Show all posts',
            onCta: () => setState(() {
              _search.clear();
              _filter = FeedFilter.all;
            }),
          ),
      ],
    );
  }
}
