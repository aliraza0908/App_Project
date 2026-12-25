import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../ai/smart_helper.dart';

class StudentHomePage extends StatelessWidget {
  const StudentHomePage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final feed = s.posts
        .where((p) => !s.onlySavedFeed || p.saved)
        .take(2)
        .toList();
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
    return TPage(
      title: 'Good to see you, ${s.name}.',
      subtitle: 'Your next opportunity starts here.',
      tag: 'STUDENT / HOME',
      children: [
        HeroBanner(
          heading: 'Your next opportunity starts right here.',
          caption:
              'Put your skills to work and meet people who appreciate them.',
          cta: 'Explore projects',
          onTap: () => Nav.go(context, 'discover_gigs'),
        ),
        if (s.posts.where((p) => p.author == s.name).isNotEmpty ||
            s.portfolio.isNotEmpty)
          Row(
            children: [
              if (s.posts.where((p) => p.author == s.name).isNotEmpty)
                StatTile(
                  '${s.posts.where((p) => p.author == s.name).length}',
                  'Your posts',
                  icon: Icons.article_outlined,
                ),
              if (s.posts.where((p) => p.author == s.name).isNotEmpty &&
                  s.portfolio.isNotEmpty)
                const SizedBox(width: 8),
              if (s.portfolio.isNotEmpty)
                StatTile(
                  '${s.portfolio.length}',
                  'Portfolio',
                  icon: Icons.folder_open,
                ),
            ],
          ),
        TCard(
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: avatar(
                  s.name,
                  photoUrl: s.photoUrl.isEmpty ? null : s.photoUrl,
                ),
                title: const Text('What have you been working on?'),
                subtitle: const Text('Share an update with your network'),
                trailing: const Icon(Icons.add),
                onTap: () => Nav.go(context, 'create_post'),
              ),
              const Divider(),
              Wrap(
                spacing: 12,
                children: [
                  TextButton.icon(
                    onPressed: () => Nav.open(context, 'create_post', 'Photo'),
                    icon: const Icon(Icons.image_outlined),
                    label: const Text('Photo'),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        Nav.open(context, 'create_post', 'Project'),
                    icon: const Icon(Icons.folder_outlined),
                    label: const Text('Project'),
                  ),
                  TextButton.icon(
                    onPressed: () => Nav.go(context, 'add_portfolio_project'),
                    icon: const Icon(Icons.collections_bookmark_outlined),
                    label: const Text('Portfolio'),
                  ),
                ],
              ),
            ],
          ),
        ),
        TButton(
          'Discover companies',
          outline: true,
          icon: Icons.business_outlined,
          onTap: () => Nav.go(context, 'companies'),
        ),
        space,
        sectionHeader(
          'Community feed',
          'See all',
          () => Nav.go(context, 'explore_feed'),
        ),
        if (s.loading && feed.isEmpty) const SkeletonList(count: 2),
        for (final p in feed) postTile(context, p),
        if (!s.loading && feed.isEmpty)
          EmptyState(
            icon: Icons.dynamic_feed_outlined,
            title: s.onlySavedFeed ? 'No saved posts' : 'No posts yet',
            message: s.onlySavedFeed
                ? 'Bookmark a post and it will appear here. Turn off "Show only saved feed posts" in Settings to see everything.'
                : 'Share the first update with the Talaash community.',
            ctaLabel: 'Create a post',
            onCta: () => Nav.go(context, 'create_post'),
          ),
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
