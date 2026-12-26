import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/retention_repository.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../domain/retention_logic.dart';
import 'retention_cards.dart';

/// Retention hub: daily feed with reasons, prompt + streak,
/// onboarding checklist + badge, who viewed your profile, skill
/// endorsement offers, weekly top project showcase, opt-in
/// leaderboard and notification digest preference. Every section
/// renders real data or an honest empty state — nothing is seeded.
class RetentionPage extends StatefulWidget {
  const RetentionPage({super.key});
  @override
  State<RetentionPage> createState() => _RetentionPageState();
}

class _RetentionPageState extends State<RetentionPage> {
  final _repo = RetentionRepository();
  List<ProfileViewer> _viewers = [];
  List<
    ({
      String docId,
      String endorserId,
      String endorserName,
      String? endorserPhoto,
      String skill,
    })
  >
  _offers = [];
  List<({ActivityStats stats, int rank})> _leaderboard = [];
  Set<String> _promptDays = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final s = TalaashScope.of(context);
    final uid = s.uid;
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final results = await Future.wait([
        _repo.fetchMyViewers(uid),
        _repo.fetchEndorsementOffers(uid),
        _repo.loadOwnState(uid),
        _loadLeaderboard(s),
      ]);
      if (!mounted) return;
      setState(() {
        _viewers = results[0] as List<ProfileViewer>;
        _offers =
            results[1]
                as List<
                  ({
                    String docId,
                    String endorserId,
                    String endorserName,
                    String? endorserPhoto,
                    String skill,
                  })
                >;
        _promptDays =
            (results[2]
                    as ({
                      DigestPreference digest,
                      Set<String> promptDays,
                      bool checklistDismissed,
                    }))
                .promptDays;
        _leaderboard = results[3] as List<({ActivityStats stats, int rank})>;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not load your activity. Check your connection.';
        });
      }
    }
  }

  /// Leaderboard from opted-in user docs + real post activity in the
  /// store + each opted-in member's real portfolio count.
  Future<List<({ActivityStats stats, int rank})>> _loadLeaderboard(
    TalaashStore s,
  ) async {
    final users = await _repo.fetchOptedInUsers();
    final stats = <ActivityStats>[];
    for (final user in users.take(30)) {
      final uid = user['_id'] as String;
      var portfolioItems = 0;
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('portfolio')
            .count()
            .get();
        portfolioItems = snap.count ?? 0;
      } catch (_) {
        portfolioItems = 0;
      }
      final ownPosts = s.posts.where((p) => p.ownerId == uid).toList();
      stats.add(
        ActivityStats(
          uid: uid,
          name: (user['name'] as String?)?.trim().isNotEmpty == true
              ? user['name'] as String
              : 'Talaash member',
          photoUrl: user['photoUrl'] as String?,
          optedIn: true,
          posts: ownPosts.length,
          likesReceived: ownPosts.fold(0, (total, p) => total + p.likes),
          commentsGiven: s.posts
              .expand((p) => p.commentDetails)
              .where((c) => c.authorId == uid)
              .length,
          endorsements: (user['endorsements'] as num?)?.toInt() ?? 0,
          portfolioItems: portfolioItems,
        ),
      );
    }
    return rankLeaderboard(stats);
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final checklist = checklistForStore(s);
    final percent = checklistPercent(checklist);
    final badge = profileBadge(percent);
    final today = DateTime.now();
    final streak = currentStreak(_promptDays, today: today);
    final daily = rankDailyFeed(
      s.posts.where((p) => p.ownerId != s.uid).toList(),
      reasonsOf: (p) => reasonsForPost(s, p),
      createdAtOf: (p) => p.createdAt,
      limit: 5,
    );
    final myEndorsements = endorsementsBySkill(
      s.myApprovedEndorsements.map(
        (e) => (skill: e.skill, endorserName: e.endorserName, status: e.status),
      ),
    );
    return TPage(
      title: 'Your daily Talaash',
      subtitle: 'Real activity, honest reasons, no fake numbers.',
      tag: 'RETENTION / DAILY',
      children: [
        if (_error != null) TCard(child: Text(_error!)),
        // ---- Onboarding checklist + badge ----
        sectionHeader('Profile checklist'),
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$percent% complete',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (badge != null) tag('🏅 $badge'),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: percent / 100),
              const SizedBox(height: 8),
              for (final item in checklist)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(
                    item.done
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    size: 20,
                  ),
                  title: Text(
                    item.label,
                    style: TextStyle(
                      decoration: item.done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  trailing: item.done
                      ? null
                      : const Icon(Icons.chevron_right, size: 18),
                  onTap: item.done ? null : () => Nav.go(context, item.route),
                ),
            ],
          ),
        ),
        // ---- Daily prompt + streak ----
        sectionHeader('Daily skill prompt'),
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(dailyPrompt(day: today, mySkillsText: s.skills)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  tag(
                    streak > 0
                        ? '🔥 $streak-day streak (self-marked)'
                        : 'No streak yet — mark today done after doing it',
                  ),
                  if (longestStreak(_promptDays) > streak)
                    tag('Best: ${longestStreak(_promptDays)} days'),
                ],
              ),
            ],
          ),
        ),
        // ---- Daily feed with reasons ----
        sectionHeader('For you today'),
        if (daily.isEmpty)
          const EmptyState(
            icon: Icons.dynamic_feed_outlined,
            title: 'Nothing to recommend yet',
            message:
                'Follow people or add your skills, and posts matching '
                'them will appear here with the reason why.',
          )
        else
          for (final p in daily) ...[
            postTile(context, p),
            FeedReasonChips(post: p),
          ],
        // ---- Project showcase weekly top ----
        const WeeklyShowcaseSection(),
        // ---- Who viewed ----
        sectionHeader('Who viewed your profile'),
        if (_loading)
          const SkeletonList(count: 2)
        else if (_viewers.isEmpty)
          const EmptyState(
            icon: Icons.visibility_outlined,
            title: 'No profile views yet',
            message:
                'When a signed-in member opens your profile, they '
                'will appear here. Views are never invented.',
          )
        else
          for (final viewer in _viewers)
            TCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: clickableAvatar(
                  context,
                  viewer.viewerName,
                  photoUrl: viewer.viewerPhoto,
                  uid: viewer.viewerId,
                ),
                title: Text(viewer.viewerName),
                subtitle: Text(
                  viewer.viewDays > 1
                      ? 'Viewed on ${viewer.viewDays} different days'
                      : 'Viewed your profile',
                ),
                trailing: Text(relativeTime(viewer.lastViewedAt)),
                onTap: () => openProfileByUid(context, viewer.viewerId),
              ),
            ),
        // ---- Skill endorsements ----
        sectionHeader('Skill endorsements'),
        if (_offers.isNotEmpty)
          for (final offer in _offers)
            TCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: clickableAvatar(
                      context,
                      offer.endorserName,
                      photoUrl: offer.endorserPhoto,
                      uid: offer.endorserId,
                    ),
                    title: Text(
                      '${offer.endorserName} offered to endorse your '
                      '${offer.skill} skill',
                    ),
                    subtitle: const Text(
                      'Accepting sends them the endorsement request '
                      'to approve.',
                    ),
                  ),
                  Row(
                    children: [
                      FilledButton(
                        onPressed: () async {
                          try {
                            await _repo.acceptEndorsementOffer(
                              uid: s.uid!,
                              myName: s.name,
                              offerDocId: offer.docId,
                              endorserId: offer.endorserId,
                              endorserName: offer.endorserName,
                              skill: offer.skill,
                            );
                            if (mounted) {
                              setState(
                                () => _offers = _offers
                                    .where((o) => o.docId != offer.docId)
                                    .toList(),
                              );
                            }
                            if (context.mounted) {
                              toast(
                                context,
                                'Accepted. ${offer.endorserName} approves it in Endorsements.',
                              );
                            }
                          } catch (_) {
                            if (context.mounted) {
                              toast(context, 'Could not accept. Try again.');
                            }
                          }
                        },
                        child: const Text('Accept'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () async {
                          try {
                            await _repo.declineEndorsementOffer(
                              s.uid!,
                              offer.docId,
                            );
                            if (mounted) {
                              setState(
                                () => _offers = _offers
                                    .where((o) => o.docId != offer.docId)
                                    .toList(),
                              );
                            }
                          } catch (_) {}
                        },
                        child: const Text('Decline'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        if (myEndorsements.isEmpty && _offers.isEmpty)
          const EmptyState(
            icon: Icons.verified_outlined,
            title: 'No endorsements yet',
            message:
                'Connections can endorse skills you list on your '
                'profile. Open a connection\'s profile to endorse them, '
                'or request one from the Endorsements screen.',
          )
        else
          for (final group in myEndorsements)
            TCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.verified_outlined),
                title: Text('${group.skill} · ${group.count}'),
                subtitle: Text('Endorsed by ${group.endorsers.join(', ')}'),
              ),
            ),
        TButton(
          'Open endorsements',
          outline: true,
          icon: Icons.verified_outlined,
          onTap: () => Nav.go(context, 'endorsements'),
        ),
        space,
        // ---- Leaderboard ----
        sectionHeader('Activity leaderboard'),
        const LeaderboardOptInCard(),
        if (_loading)
          const SkeletonList(count: 2)
        else if (_leaderboard.isEmpty)
          const EmptyState(
            icon: Icons.leaderboard_outlined,
            title: 'Leaderboard is empty',
            message:
                'Only members who opt in and have real activity '
                'appear here. Be the first to opt in above.',
          )
        else ...[
          secondary(
            'Score = endorsements×10 + portfolio×5 + posts×2 + '
            'comments×2 + likes received. Real activity only.',
          ),
          const SizedBox(height: 10),
          for (final entry in _leaderboard)
            TCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: clickableAvatar(
                  context,
                  entry.stats.name,
                  photoUrl: entry.stats.photoUrl,
                  uid: entry.stats.uid,
                ),
                title: Text('#${entry.rank}  ${entry.stats.name}'),
                subtitle: Text(
                  '${entry.stats.posts} posts · '
                  '${entry.stats.likesReceived} likes · '
                  '${entry.stats.endorsements} endorsements · '
                  '${entry.stats.portfolioItems} portfolio',
                ),
                trailing: tag('${entry.stats.score} pts'),
                onTap: () => openProfileByUid(context, entry.stats.uid),
              ),
            ),
        ],
        // ---- Digest preference ----
        sectionHeader('Notifications'),
        const DigestPreferenceCard(),
      ],
    );
  }
}
