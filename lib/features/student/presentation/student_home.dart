import 'package:flutter/material.dart';

import '../../../core/algorithms/network_graph.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/member_directory.dart';
import '../../../data/network_repository.dart';
import '../../../data/people_suggestions.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../ai/smart_helper.dart';
import '../../retention/presentation/retention_cards.dart';
import '../domain/linkedin_profile.dart';
import 'profile_widgets.dart';

/// LinkedIn-style home: profile summary card on the left (stacked
/// on top on mobile), Start-a-post composer with Video / Photo /
/// Article shortcuts, For you / Network tabs, Top / Recent sort,
/// the feed, and Add-to-feed people suggestions. Retention cards
/// and skill-matched gigs stay below the feed.
class StudentHomePage extends StatefulWidget {
  const StudentHomePage({super.key});
  @override
  State<StudentHomePage> createState() => _StudentHomePageState();
}

class _StudentHomePageState extends State<StudentHomePage> {
  FeedTab _tab = FeedTab.forYou;
  FeedSort _sort = FeedSort.top;
  int _visibleCount = 10;
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    // Infinite scroll: grow the rendered window near the bottom.
    _scrollController.addListener(() {
      if (!_scrollController.hasClients) return;
      final pos = _scrollController.position;
      if (pos.pixels > pos.maxScrollExtent - 600) {
        setState(() => _visibleCount += 10);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }
  // Cached so rebuilds do not resubscribe the Firestore streams.
  late final _profilesStream = MemberDirectory.watchProfiles();
  late final _graphStream = NetworkRepository.instance.watchGraph();

  /// Left profile summary card (mobile: stacked above the feed).
  Widget _summaryCard(BuildContext context, TalaashStore s) {
    final headline = s.headline.trim().isNotEmpty
        ? s.headline.trim()
        : (s.skills.trim().isNotEmpty
              ? s.skills.split(',').take(3).join(' · ')
              : 'Student · Semester ${s.semester}');
    return TCard(
      padding: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileCover(coverUrl: s.coverUrl, height: 64),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.translate(
                  offset: const Offset(0, -28),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: context.surfaceColor, width: 3),
                    ),
                    child: avatar(
                      s.name,
                      radius: 34,
                      photoUrl: s.photoUrl.isEmpty ? null : s.photoUrl,
                    ),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              s.name.isEmpty ? 'Your profile' : s.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -.4,
                              ),
                            ),
                          ),
                          if (s.myVerified) ...[
                            const SizedBox(width: 6),
                            verifiedTick(size: 19),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        headline,
                        style: TextStyle(
                          color: context.mutedColor,
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                      if (s.university.trim().isNotEmpty ||
                          s.city.trim().isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          [
                            if (s.university.trim().isNotEmpty)
                              s.university.trim(),
                            if (s.city.trim().isNotEmpty) s.city.trim(),
                          ].join(' · '),
                          style: TextStyle(
                            color: context.mutedColor,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      const Divider(height: 26),
                      InkWell(
                        onTap: () => Nav.go(context, 'connections'),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Connections',
                                style: TextStyle(
                                  color: context.mutedColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            Text(
                              '${s.myConnections}',
                              style: const TextStyle(
                                color: Pal.tealDeep,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () => Nav.go(context, 'student_interviews'),
                        child: const Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Interviews',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Icon(Icons.event_available_outlined, size: 18),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Followers',
                              style: TextStyle(
                                color: context.mutedColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          Text(
                            '${s.myFollowers}',
                            style: const TextStyle(
                              color: Pal.tealDeep,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Profile views',
                              style: TextStyle(
                                color: context.mutedColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          Text(
                            '${s.myProfileViews}',
                            style: const TextStyle(
                              color: Pal.tealDeep,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      if (s.openToWork) ...[
                        const SizedBox(height: 12),
                        tag('OPEN TO WORK'),
                      ],
                      const SizedBox(height: 14),
                      TButton(
                        'View profile',
                        outline: true,
                        icon: Icons.person_outline_rounded,
                        onTap: () => Nav.go(context, 'my_profile'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Start-a-post composer with Video / Photo / Article shortcuts.
  Widget _composer(BuildContext context, TalaashStore s) {
    return TCard(
      child: Column(
        children: [
          Row(
            children: [
              avatar(
                s.name,
                radius: 22,
                photoUrl: s.photoUrl.isEmpty ? null : s.photoUrl,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Nav.go(context, 'create_post'),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                  ),
                  child: Text(
                    'Start a post',
                    style: TextStyle(
                      color: context.mutedColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceAround,
            spacing: 4,
            children: [
              TextButton.icon(
                onPressed: () => Nav.open(context, 'create_post', 'Video'),
                icon: const Icon(Icons.videocam_outlined, color: Pal.tealDeep),
                label: const Text('Video'),
              ),
              TextButton.icon(
                onPressed: () => Nav.open(context, 'create_post', 'Photo'),
                icon: const Icon(Icons.image_outlined, color: Pal.tealDeep),
                label: const Text('Photo'),
              ),
              TextButton.icon(
                onPressed: () => Nav.open(context, 'create_post', 'Article'),
                icon: const Icon(Icons.article_outlined, color: Pal.gold),
                label: const Text('Article'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// For you / Network tabs + Top / Recent sort.
  Widget _feedControls(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ChoiceChip(
            label: const Text('For you'),
            selected: _tab == FeedTab.forYou,
            onSelected: (_) => setState(() => _tab = FeedTab.forYou),
          ),
          ChoiceChip(
            label: const Text('Network'),
            selected: _tab == FeedTab.network,
            onSelected: (_) => setState(() => _tab = FeedTab.network),
          ),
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
              DropdownMenuItem(value: FeedSort.recent, child: Text('Recent')),
            ],
            onChanged: (value) => setState(() => _sort = value ?? FeedSort.top),
          ),
        ],
      ),
    );
  }

  /// Add-to-feed suggestions: real people-you-may-know ranking
  /// (mutuals / shared skills / same institute), with an honest
  /// fallback to other discoverable students when there is no
  /// graph signal yet.
  Widget _addToFeed(BuildContext context, TalaashStore s) {
    return StreamBuilder<Map<String, Map<String, dynamic>>>(
      stream: _profilesStream,
      builder: (context, snap) {
        final docs = snap.data ?? const {};
        return StreamBuilder<NetworkGraph>(
          stream: _graphStream,
          builder: (context, graphSnap) {
            final graph = graphSnap.data ?? NetworkGraph.fromEdges(const []);
            final suggestions = suggestPeople(
              myUid: s.uid,
              mySkills: s.skills,
              myUniversity: s.university,
              members: s.members,
              docs: docs,
              graph: graph,
              limit: 3,
            );
            final people = suggestions.isNotEmpty
                ? [for (final suggestion in suggestions) suggestion.member]
                : s.members
                      .where(
                        (m) =>
                            !m.blocked &&
                            !m.connected &&
                            !m.followingByMe &&
                            m.discoverable &&
                            (m.role.isEmpty || m.role == 'student') &&
                            isDiscoverableStudent(docs[m.uid]),
                      )
                      .take(3)
                      .toList();
            if (people.isEmpty) return const SizedBox.shrink();
            return TCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  tTitle('Add to your feed', size: 18),
                  const SizedBox(height: 4),
                  secondary(
                    suggestions.isNotEmpty
                        ? 'From your network, shared skills and institute.'
                        : 'Students on Talaash you may know.',
                  ),
                  const SizedBox(height: 8),
                  for (final m in people)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: avatar(m.name, radius: 20, photoUrl: m.photoUrl),
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(
                              m.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (m.verified) ...[
                            const SizedBox(width: 5),
                            verifiedTick(size: 15),
                          ],
                        ],
                      ),
                      subtitle: Text(
                        m.headline.isNotEmpty
                            ? m.headline
                            : (m.university.isNotEmpty
                                  ? m.university
                                  : m.skill),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: OutlinedButton(
                        onPressed: () => s.toggleConnection(m),
                        child: Text(switch (m.connectionState) {
                          'connected' => 'Connected',
                          'pending_sent' => 'Pending',
                          'pending_received' => 'Accept',
                          _ => 'Connect',
                        }),
                      ),
                      onTap: () {
                        s.activeMemberId = m.id;
                        Nav.go(context, 'talent_profile');
                      },
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => Nav.go(context, 'people_discovery'),
                      child: const Text('View all recommendations'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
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
        // Not-interested posts stay hidden.
        .where((p) => p.docId == null || !s.hiddenPostIds.contains(p.docId))
        // Scheduled posts appear when due (author sees them early).
        .where(
          (p) =>
              p.scheduledAt == null ||
              !p.scheduledAt!.isAfter(now) ||
              s.isOwnPost(p),
        )
        // Connections-only audience: author + accepted connections.
        .where(
          (p) =>
              p.audience != 'connections' ||
              s.isOwnPost(p) ||
              connectedUids.contains(p.ownerId),
        )
        .toList();
    final networkUids = <String>{
      ...s.followingIds,
      for (final m in s.members)
        if (m.connected && m.uid != null) m.uid!,
    };
    final tabbed = _tab == FeedTab.network
        ? networkFeedPosts(base, myUid: s.uid, networkUids: networkUids)
        : base;
    final sorted = sortFeedPosts(tabbed, _sort);
    final feed = sorted.take(_visibleCount).toList();
    final hasMore = sorted.length > feed.length;
    // Real impressions: posts actually rendered in my feed count
    // once per session for their authors (never my own posts).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) s.recordPostImpressions(feed);
    });

    // Real on-device matching against profile skills when we have
    // them; otherwise these are simply the latest gigs — labelled
    // honestly either way. Own gigs never appear.
    final others = s.gigs.where((g) => g.ownerId != s.uid).toList();
    final matched = s.skills.trim().isEmpty
        ? <({TGig gig, int score, List<String> matched})>[]
        : (others
                  .map((g) {
                    final m = SmartHelper.matchScore(
                      gigText: '${g.title} ${g.category} ${g.description}',
                      skills: s.skills,
                    );
                    return (gig: g, score: m.score, matched: m.matched);
                  })
                  .where((e) => e.score > 0)
                  .toList()
                ..sort((a, b) => b.score.compareTo(a.score)))
              .take(2)
              .toList();
    final gigSection = matched.isNotEmpty
        ? matched.map((e) => e.gig).toList()
        : others.take(2).toList();
    final gigHeading = matched.isNotEmpty
        ? 'Matched to your skills'
        : 'Latest gigs';

    Widget feedColumn() => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _composer(context, s),
        _feedControls(context),
        if (s.loading && feed.isEmpty) const SkeletonList(count: 2),
        for (final p in feed) postTile(context, p),
        if (hasMore)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (!s.loading && feed.isEmpty)
          EmptyState(
            icon: Icons.dynamic_feed_outlined,
            title: s.onlySavedFeed
                ? 'No saved posts'
                : _tab == FeedTab.network
                ? 'Nothing from your network yet'
                : 'No posts yet',
            message: s.onlySavedFeed
                ? 'Bookmark a post and it will appear here. Turn off "Show only saved feed posts" in Settings to see everything.'
                : _tab == FeedTab.network
                ? 'Connect with people or follow them, and their posts will show here. The For you tab has everything.'
                : 'Share the first update with the Talaash community.',
            ctaLabel: _tab == FeedTab.network ? 'Find people' : 'Create a post',
            onCta: () => Nav.go(
              context,
              _tab == FeedTab.network ? 'people_discovery' : 'create_post',
            ),
          ),
      ],
    );

    return TPage(
      title: 'Home',
      tag: 'STUDENT / HOME',
      hero: false,
      maxWidth: 1180,
      collapsibleBars: true,
      scrollController: _scrollController,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            // Wide desktop: 3 columns — summary | feed | suggestions.
            if (constraints.maxWidth >= 1080) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 264, child: _summaryCard(context, s)),
                  const SizedBox(width: 16),
                  Expanded(child: feedColumn()),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 300,
                    child: Column(
                      children: [
                        _addToFeed(context, s),
                        TButton(
                          'Discover companies',
                          outline: true,
                          icon: Icons.business_outlined,
                          onTap: () => Nav.go(context, 'companies'),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }
            // Tablet: summary + suggestions left, feed right.
            // Mobile: summary stacked on top, single-column feed.
            if (constraints.maxWidth >= 760) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 264,
                    child: Column(
                      children: [
                        _summaryCard(context, s),
                        _addToFeed(context, s),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: feedColumn()),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _summaryCard(context, s),
                feedColumn(),
                _addToFeed(context, s),
              ],
            );
          },
        ),
        const RetentionHomeSection(),
        TButton(
          'Discover companies',
          outline: true,
          icon: Icons.business_outlined,
          onTap: () => Nav.go(context, 'companies'),
        ),
        space,
        sectionHeader(
          gigHeading,
          'View gigs',
          () => Nav.go(context, 'discover_gigs'),
        ),
        if (s.loading && gigSection.isEmpty) const SkeletonList(count: 2),
        if (matched.isNotEmpty)
          for (final e in matched) ...[
            gigTile(context, e.gig),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  tag('${e.score}% match'),
                  const SizedBox(width: 8),
                  Expanded(
                    child: secondary(
                      'Matches your skills: ${e.matched.join(', ')}',
                    ),
                  ),
                ],
              ),
            ),
          ]
        else
          for (final g in gigSection) gigTile(context, g),
        if (!s.loading && gigSection.isEmpty)
          EmptyState(
            icon: Icons.work_outline,
            title: 'No gigs yet',
            message:
                'When students publish gigs, they will appear here. You can also publish your own.',
            ctaLabel: 'Create a gig',
            onCta: () => Nav.go(context, 'create_gig'),
          ),
      ],
    );
  }
}
