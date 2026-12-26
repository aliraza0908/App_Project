import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/retention_repository.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../domain/retention_logic.dart';

/// Shared retention widgets. Everything shown is computed from real
/// store/Firestore data; empty states say so instead of padding.

List<ChecklistItem> checklistForStore(TalaashStore s) => onboardingChecklist(
  hasPhoto: s.photoUrl.isNotEmpty,
  hasAbout: s.about.trim().length >= 20,
  hasSkills: s.skills.trim().isNotEmpty,
  hasPortfolioItem: s.portfolio.isNotEmpty,
  hasPost: s.posts.any((p) => p.ownerId != null && p.ownerId == s.uid),
  followsSomeone: s.followingIds.isNotEmpty,
  hasEndorsement: s.myApprovedEndorsements.isNotEmpty,
  discoverable: s.discoverable,
);

List<FeedReason> reasonsForPost(TalaashStore s, TPost p) => feedReasonsFor(
  postText: p.text,
  postKind: p.kind,
  authorName: p.author,
  authorId: p.ownerId,
  createdAt: p.createdAt,
  likes: p.likes,
  commentCount: p.comments.length,
  mySkillsText: s.skills,
  followingIds: s.followingIds,
  myUid: s.uid,
  now: DateTime.now(),
);

/// "Why you're seeing this" chips under a post. Renders nothing when
/// no honest reason exists.
class FeedReasonChips extends StatelessWidget {
  const FeedReasonChips({super.key, required this.post});
  final TPost post;
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final reasons = reasonsForPost(s, post);
    if (reasons.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [for (final r in reasons.take(2)) tag(r.label)],
      ),
    );
  }
}

Future<void> showCommentDialog(BuildContext context, TPost post) async {
  final s = TalaashScope.of(context);
  final controller = TextEditingController();
  final text = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Add a comment'),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: 1000,
        decoration: const InputDecoration(
          hintText: 'Say something specific and helpful',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, controller.text.trim()),
          child: const Text('Comment'),
        ),
      ],
    ),
  );
  if (text != null && text.isNotEmpty) s.comment(post, text);
}

/// Like/comment row for a showcase post, wired to the real store
/// actions (same Firestore writes as the feed).
class ShowcaseActions extends StatelessWidget {
  const ShowcaseActions({super.key, required this.post});
  final TPost post;
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return Row(
      children: [
        IconButton(
          tooltip: post.liked ? 'Unlike' : 'Like',
          icon: Icon(
            post.liked ? Icons.favorite : Icons.favorite_border,
            size: 20,
          ),
          onPressed: () => s.toggleLike(post),
        ),
        Text('${post.likes}'),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Comment',
          icon: const Icon(Icons.mode_comment_outlined, size: 20),
          onPressed: () => showCommentDialog(context, post),
        ),
        Text('${post.comments.length}'),
        const Spacer(),
        TextButton(
          onPressed: () {
            s.activePostId = post.id;
            Nav.go(context, 'post_details');
          },
          child: const Text('Open'),
        ),
      ],
    );
  }
}

/// Weekly top project showcase: real Project posts from the last
/// 7 days ranked by real likes/comments. Hidden entirely when no
/// project earned engagement this week — never padded.
class WeeklyShowcaseSection extends StatelessWidget {
  const WeeklyShowcaseSection({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final top = weeklyTopShowcase(
      s.posts,
      kindOf: (p) => p.kind,
      likesOf: (p) => p.likes,
      commentCountOf: (p) => p.comments.length,
      createdAtOf: (p) => p.createdAt,
      now: DateTime.now(),
      limit: 3,
    );
    if (top.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionHeader('Top projects this week'),
        for (var i = 0; i < top.length; i++)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    tag('#${i + 1} this week'),
                    const SizedBox(width: 8),
                    Expanded(child: secondary(top[i].author)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(top[i].text, maxLines: 3, overflow: TextOverflow.ellipsis),
                ShowcaseActions(post: top[i]),
              ],
            ),
          ),
      ],
    );
  }
}

/// Home section: onboarding checklist (until complete/dismissed),
/// daily skill prompt + streak, and "For you today" posts with the
/// honest reason each one is shown.
class RetentionHomeSection extends StatefulWidget {
  const RetentionHomeSection({super.key});
  @override
  State<RetentionHomeSection> createState() => _RetentionHomeSectionState();
}

class _RetentionHomeSectionState extends State<RetentionHomeSection> {
  final _repo = RetentionRepository();
  Set<String> _promptDays = {};
  bool _checklistDismissed = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final uid = TalaashScope.of(context).uid;
    if (uid == null) return;
    try {
      final state = await _repo.loadOwnState(uid);
      if (!mounted) return;
      setState(() {
        _promptDays = state.promptDays;
        _checklistDismissed = state.checklistDismissed;
        _loaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    if (s.uid == null) return const SizedBox.shrink();
    final checklist = checklistForStore(s);
    final percent = checklistPercent(checklist);
    final badge = profileBadge(percent);
    final today = DateTime.now();
    final doneToday = _promptDays.contains(dayKey(today));
    final streak = currentStreak(_promptDays, today: today);
    final daily = rankDailyFeed(
      s.posts.where((p) => p.ownerId != s.uid).toList(),
      reasonsOf: (p) => reasonsForPost(s, p),
      createdAtOf: (p) => p.createdAt,
      limit: 3,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_loaded && !_checklistDismissed && percent < 100)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Finish setting up your profile',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text('$percent%'),
                    IconButton(
                      tooltip: 'Dismiss checklist',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () async {
                        setState(() => _checklistDismissed = true);
                        try {
                          await _repo.setChecklistDismissed(s.uid!, true);
                        } catch (_) {}
                      },
                    ),
                  ],
                ),
                LinearProgressIndicator(value: percent / 100),
                const SizedBox(height: 8),
                for (final item in checklist.where((i) => !i.done).take(3))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: const Icon(Icons.radio_button_unchecked, size: 20),
                    title: Text(item.label),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => Nav.go(context, item.route),
                  ),
                TextButton(
                  onPressed: () => Nav.go(context, 'retention'),
                  child: const Text('See full checklist'),
                ),
              ],
            ),
          ),
        if (badge != null && percent >= 100)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: tag('🏅 $badge'),
          ),
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.local_fire_department_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      streak > 0
                          ? 'Daily skill prompt · $streak-day streak'
                          : 'Daily skill prompt',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(dailyPrompt(day: today, mySkillsText: s.skills)),
              const SizedBox(height: 4),
              secondary(
                doneToday
                    ? 'Marked done by you today. Come back tomorrow to keep the streak.'
                    : 'Completion is self-marked — only mark it when you actually did it.',
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: doneToday
                        ? null
                        : () async {
                            try {
                              final updated = await _repo.markPromptDone(
                                s.uid!,
                                _promptDays,
                              );
                              if (mounted) {
                                setState(() => _promptDays = updated);
                              }
                            } catch (_) {
                              if (context.mounted) {
                                toast(
                                  context,
                                  'Could not save. Check your connection.',
                                );
                              }
                            }
                          },
                    child: Text(doneToday ? 'Done today ✓' : 'Mark done'),
                  ),
                  OutlinedButton(
                    onPressed: () => Nav.go(context, 'create_post'),
                    child: const Text('Share your progress'),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (daily.isNotEmpty) ...[
          sectionHeader(
            'For you today',
            'See all',
            () => Nav.go(context, 'retention'),
          ),
          for (final p in daily) ...[
            postTile(context, p),
            FeedReasonChips(post: p),
          ],
        ],
      ],
    );
  }
}

/// Notification digest preference picker (Settings + Retention page).
class DigestPreferenceCard extends StatefulWidget {
  const DigestPreferenceCard({super.key});
  @override
  State<DigestPreferenceCard> createState() => _DigestPreferenceCardState();
}

class _DigestPreferenceCardState extends State<DigestPreferenceCard> {
  final _repo = RetentionRepository();
  DigestPreference _pref = DigestPreference.instant;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final uid = TalaashScope.of(context).uid;
    if (uid == null) return;
    try {
      final state = await _repo.loadOwnState(uid);
      if (mounted) {
        setState(() {
          _pref = state.digest;
          _loaded = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Notification digest',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          secondary(
            'Choose how activity notifications are grouped. '
            'Messages are never hidden.',
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in DigestPreference.values)
                ChoiceChip(
                  label: Text(option.label),
                  selected: _loaded && _pref == option,
                  onSelected: !_loaded || s.uid == null
                      ? null
                      : (_) async {
                          final previous = _pref;
                          setState(() => _pref = option);
                          try {
                            await _repo.saveDigestPreference(s.uid!, option);
                          } catch (_) {
                            if (mounted) setState(() => _pref = previous);
                            if (context.mounted) {
                              toast(context, 'Could not save this preference.');
                            }
                          }
                        },
                ),
            ],
          ),
          const SizedBox(height: 6),
          secondary(_pref.description),
        ],
      ),
    );
  }
}

/// Leaderboard opt-in switch (Settings + Retention page). Off by
/// default; only opted-in members ever appear on the leaderboard.
class LeaderboardOptInCard extends StatefulWidget {
  const LeaderboardOptInCard({super.key});
  @override
  State<LeaderboardOptInCard> createState() => _LeaderboardOptInCardState();
}

class _LeaderboardOptInCardState extends State<LeaderboardOptInCard> {
  final _repo = RetentionRepository();
  bool _optedIn = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final uid = TalaashScope.of(context).uid;
    if (uid == null) return;
    try {
      final value = await _repo.loadLeaderboardOptIn(uid);
      if (mounted) {
        setState(() {
          _optedIn = value;
          _loaded = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TCard(
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Show me on the activity leaderboard'),
        subtitle: const Text(
          'Opt-in only. Ranking uses real activity: endorsements, '
          'portfolio, posts, comments and likes received.',
        ),
        value: _optedIn,
        onChanged: !_loaded || s.uid == null
            ? null
            : (v) async {
                final previous = _optedIn;
                setState(() => _optedIn = v);
                try {
                  await _repo.setLeaderboardOptIn(s.uid!, v);
                } catch (_) {
                  if (mounted) setState(() => _optedIn = previous);
                  if (context.mounted) {
                    toast(context, 'Could not save this setting.');
                  }
                }
              },
      ),
    );
  }
}

/// "Endorse a skill" button for a member profile. Only connections
/// (follow relationship either way) can offer, only for skills the
/// member actually lists; the member accepts, then the endorser
/// approves in the existing Endorsements flow.
class EndorseSkillButton extends StatelessWidget {
  const EndorseSkillButton({super.key, required this.member});
  final TMember member;

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final skills = parseSkills(
      member.skillsText.isNotEmpty ? member.skillsText : member.skill,
    );
    final isConnection =
        member.uid != null &&
        (s.followingIds.contains(member.uid) ||
            s.myFollowerIds.contains(member.uid));
    if (member.uid == null || member.uid == s.uid || skills.isEmpty) {
      return const SizedBox.shrink();
    }
    return TButton(
      'Endorse a skill',
      outline: true,
      icon: Icons.verified_outlined,
      onTap: () async {
        if (!isConnection) {
          toast(
            context,
            'Endorsements are for connections — follow each other first.',
          );
          return;
        }
        final skill = await showDialog<String>(
          context: context,
          builder: (ctx) => SimpleDialog(
            title: Text('Endorse ${member.name} for…'),
            children: [
              for (final skill in skills)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, skill),
                  child: Text(skill),
                ),
            ],
          ),
        );
        if (skill == null || !context.mounted) return;
        final already = s.endorsements.any(
          (e) =>
              e.studentId == member.uid &&
              e.endorserId == s.uid &&
              e.skill.toLowerCase() == skill.toLowerCase() &&
              e.status != 'declined',
        );
        final block = endorsementBlockReason(
          endorserId: s.uid,
          targetId: member.uid,
          skill: skill,
          targetSkillsText: skills.join(', '),
          isConnection: isConnection,
          alreadyEndorsedOrOffered: already,
        );
        if (block != null) {
          toast(context, block);
          return;
        }
        final ok = await RetentionRepository().offerEndorsement(
          endorserId: s.uid!,
          endorserName: s.name,
          endorserPhoto: s.photoUrl.isEmpty ? null : s.photoUrl,
          targetId: member.uid!,
          skill: skill,
        );
        if (context.mounted) {
          toast(
            context,
            ok
                ? 'Offer sent. ${member.name} can accept it, then you approve in Endorsements.'
                : 'Already offered, or could not send. Check Endorsements.',
          );
        }
      },
    );
  }
}
