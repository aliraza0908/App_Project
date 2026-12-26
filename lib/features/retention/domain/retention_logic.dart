/// Ethical retention logic (web parity): every number here is derived
/// from real activity only — no seeded viewers, endorsements, streaks
/// or leaderboard entries. Pure Dart, unit-tested in
/// test/retention_logic_test.dart.
library;

// ---------------------------------------------------------------------
// Daily feed reasons
// ---------------------------------------------------------------------

/// One honest reason a post is shown in "For you today". A reason is
/// only produced when the underlying fact is true.
class FeedReason {
  const FeedReason(this.label, this.weight);
  final String label;

  /// Ranking weight; higher sorts earlier. Never shown to the user.
  final int weight;
}

List<String> parseSkills(String skillsText) => skillsText
    .split(RegExp(r'[,;/|]'))
    .map((s) => s.trim())
    .where((s) => s.length >= 2)
    .toList();

/// Skills from [mySkillsText] that literally appear in [text]
/// (case-insensitive, whole-phrase). No fuzzy guessing.
List<String> matchedSkillsIn(String text, String mySkillsText) {
  final haystack = ' ${text.toLowerCase()} ';
  return parseSkills(
    mySkillsText,
  ).where((skill) => haystack.contains(skill.toLowerCase())).toList();
}

/// Reasons for one post. [authorId] null (legacy post) simply yields
/// no follow reason — never invented.
List<FeedReason> feedReasonsFor({
  required String postText,
  required String postKind,
  required String authorName,
  required String? authorId,
  required DateTime? createdAt,
  required int likes,
  required int commentCount,
  required String mySkillsText,
  required Set<String> followingIds,
  required String? myUid,
  required DateTime now,
}) {
  final reasons = <FeedReason>[];
  if (authorId != null && authorId == myUid) {
    reasons.add(const FeedReason('Your own post', 1));
  } else if (authorId != null && followingIds.contains(authorId)) {
    reasons.add(FeedReason('You follow $authorName', 40));
  }
  final matched = matchedSkillsIn(postText, mySkillsText);
  if (matched.isNotEmpty) {
    reasons.add(
      FeedReason('Matches your skill: ${matched.take(2).join(', ')}', 30),
    );
  }
  if (postKind == 'Project') {
    reasons.add(const FeedReason('Project showcase', 10));
  }
  if (createdAt != null) {
    final age = now.difference(createdAt);
    if (!age.isNegative && age.inHours < 24) {
      reasons.add(const FeedReason('Posted in the last 24 hours', 15));
    } else if (!age.isNegative && age.inDays < 7) {
      reasons.add(const FeedReason('Posted this week', 5));
    }
  }
  if (commentCount >= 3) {
    reasons.add(FeedReason('Active discussion · $commentCount comments', 8));
  } else if (likes >= 5) {
    reasons.add(FeedReason('$likes people liked this', 6));
  }
  reasons.sort((a, b) => b.weight.compareTo(a.weight));
  return reasons;
}

int feedScore(List<FeedReason> reasons) =>
    reasons.fold(0, (sum, r) => sum + r.weight);

/// Ranks [items] for the daily section: reason score first, then
/// newest. Posts with no honest reason are dropped, not padded in.
List<T> rankDailyFeed<T>(
  List<T> items, {
  required List<FeedReason> Function(T) reasonsOf,
  required DateTime? Function(T) createdAtOf,
  int limit = 5,
}) {
  final scored = [
    for (final item in items)
      if (feedScore(reasonsOf(item)) > 0)
        (item: item, score: feedScore(reasonsOf(item))),
  ];
  scored.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final at = createdAtOf(a.item) ?? DateTime(0);
    final bt = createdAtOf(b.item) ?? DateTime(0);
    return bt.compareTo(at);
  });
  return scored.take(limit).map((e) => e.item).toList();
}

// ---------------------------------------------------------------------
// Profile views — who viewed (real viewers only)
// ---------------------------------------------------------------------

class ProfileViewer {
  const ProfileViewer({
    required this.viewerId,
    required this.viewerName,
    this.viewerPhoto,
    required this.lastViewedAt,
    required this.viewDays,
  });
  final String viewerId;
  final String viewerName;
  final String? viewerPhoto;
  final DateTime lastViewedAt;

  /// Distinct calendar days this person viewed (1 view counted/day).
  final int viewDays;
}

/// Aggregates raw view records (one per viewer per day, enforced by
/// the deterministic notification doc id) into a viewer list,
/// most recent first. Self-views and anonymous records are dropped.
List<ProfileViewer> aggregateViewers(
  Iterable<
    ({String viewerId, String viewerName, String? viewerPhoto, DateTime at})
  >
  records, {
  required String? myUid,
}) {
  final byViewer =
      <
        String,
        ({String name, String? photo, DateTime last, Set<String> days})
      >{};
  for (final r in records) {
    if (r.viewerId.isEmpty || r.viewerId == myUid) continue;
    final day = dayKey(r.at);
    final existing = byViewer[r.viewerId];
    if (existing == null) {
      byViewer[r.viewerId] = (
        name: r.viewerName,
        photo: r.viewerPhoto,
        last: r.at,
        days: {day},
      );
    } else {
      existing.days.add(day);
      if (r.at.isAfter(existing.last)) {
        byViewer[r.viewerId] = (
          name: r.viewerName.isNotEmpty ? r.viewerName : existing.name,
          photo: r.viewerPhoto ?? existing.photo,
          last: r.at,
          days: existing.days,
        );
      }
    }
  }
  final viewers = [
    for (final e in byViewer.entries)
      ProfileViewer(
        viewerId: e.key,
        viewerName: e.value.name.isEmpty ? 'Talaash member' : e.value.name,
        viewerPhoto: e.value.photo,
        lastViewedAt: e.value.last,
        viewDays: e.value.days.length,
      ),
  ]..sort((a, b) => b.lastViewedAt.compareTo(a.lastViewedAt));
  return viewers;
}

// ---------------------------------------------------------------------
// Skill endorsements by connections
// ---------------------------------------------------------------------

/// Returns null when [endorserId] may offer to endorse [skill] on
/// [targetId]'s profile, else the honest blocking reason. A
/// "connection" is a real follow relationship in either direction;
/// the skill must be one the target actually lists.
String? endorsementBlockReason({
  required String? endorserId,
  required String? targetId,
  required String skill,
  required String targetSkillsText,
  required bool isConnection,
  required bool alreadyEndorsedOrOffered,
}) {
  if (endorserId == null || targetId == null) return 'Sign in again.';
  if (endorserId == targetId) return 'You cannot endorse yourself.';
  if (!isConnection) {
    return 'Endorsements are for connections — follow each other first.';
  }
  final clean = skill.trim();
  if (clean.length < 2 || clean.length > 60) {
    return 'Choose a skill (2–60 characters).';
  }
  final listed = parseSkills(
    targetSkillsText,
  ).any((s) => s.toLowerCase() == clean.toLowerCase());
  if (!listed) return 'That skill is not listed on their profile.';
  if (alreadyEndorsedOrOffered) {
    return 'You already endorsed or offered to endorse this skill.';
  }
  return null;
}

/// Approved endorsements grouped by skill, most-endorsed first.
/// Counts only real approved records passed in.
List<({String skill, int count, List<String> endorsers})> endorsementsBySkill(
  Iterable<({String skill, String endorserName, String status})> records,
) {
  final bySkill = <String, List<String>>{};
  for (final r in records) {
    if (r.status != 'approved' || r.skill.trim().isEmpty) continue;
    bySkill.putIfAbsent(r.skill.trim(), () => []).add(r.endorserName);
  }
  final out =
      [
        for (final e in bySkill.entries)
          (skill: e.key, count: e.value.length, endorsers: e.value),
      ]..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : a.skill.compareTo(b.skill);
      });
  return out;
}

// ---------------------------------------------------------------------
// Project showcase — weekly top (real engagement only)
// ---------------------------------------------------------------------

/// Engagement score for a showcase post: likes + 2×comments.
/// Zero-engagement posts score 0 and are excluded from "top".
int showcaseScore({required int likes, required int commentCount}) =>
    likes + 2 * commentCount;

bool isShowcasePost(String kind) => kind == 'Project';

/// Top showcase posts from the last 7 days with real engagement,
/// best first. Older or zero-engagement posts never appear.
List<T> weeklyTopShowcase<T>(
  List<T> items, {
  required String Function(T) kindOf,
  required int Function(T) likesOf,
  required int Function(T) commentCountOf,
  required DateTime? Function(T) createdAtOf,
  required DateTime now,
  int limit = 5,
}) {
  final cutoff = now.subtract(const Duration(days: 7));
  final eligible = items.where((item) {
    if (!isShowcasePost(kindOf(item))) return false;
    final at = createdAtOf(item);
    if (at == null || at.isBefore(cutoff) || at.isAfter(now)) return false;
    return showcaseScore(
          likes: likesOf(item),
          commentCount: commentCountOf(item),
        ) >
        0;
  }).toList();
  eligible.sort((a, b) {
    final byScore =
        showcaseScore(
          likes: likesOf(b),
          commentCount: commentCountOf(b),
        ).compareTo(
          showcaseScore(likes: likesOf(a), commentCount: commentCountOf(a)),
        );
    if (byScore != 0) return byScore;
    return (createdAtOf(b) ?? DateTime(0)).compareTo(
      createdAtOf(a) ?? DateTime(0),
    );
  });
  return eligible.take(limit).toList();
}

// ---------------------------------------------------------------------
// Daily skill prompt + streak
// ---------------------------------------------------------------------

String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Practice prompts. Generic skill-building exercises — they never
/// claim the user did anything; completion is self-marked and
/// labelled as such in the UI.
const dailyPromptTemplates = <String>[
  'Spend 20 minutes improving one small piece of your {skill} work, then share what changed.',
  'Explain one {skill} concept you learned recently in 3–4 lines, as if teaching a junior.',
  'Find one bug or rough edge in your {skill} project and fix it today.',
  'Rebuild a tiny feature using {skill} from scratch — no tutorial this time.',
  'Write down 3 mistakes you made with {skill} and what you do differently now.',
  'Review a connection\'s {skill} post and leave one specific, helpful comment.',
  'Add one real example of your {skill} work to your portfolio with a short description.',
  'Practice {skill} for 25 focused minutes, then note the one thing that clicked.',
  'Compare two ways to solve a {skill} problem and post which you prefer and why.',
  'Update your profile headline or about section to reflect your current {skill} level honestly.',
];

/// Deterministic prompt for a calendar day: same for everyone with
/// the same primary skill that day, rotates daily. Falls back to a
/// skill-free wording when the user listed no skills yet.
String dailyPrompt({required DateTime day, required String mySkillsText}) {
  final skills = parseSkills(mySkillsText);
  final skill = skills.isEmpty ? 'your main skill' : skills.first;
  final epochDay = DateTime(
    day.year,
    day.month,
    day.day,
  ).difference(DateTime(2026, 1, 1)).inDays;
  final index = epochDay.abs() % dailyPromptTemplates.length;
  return dailyPromptTemplates[index].replaceAll('{skill}', skill);
}

/// Current streak of consecutive completed days ending today, or
/// ending yesterday (today still open). [completedDays] holds
/// dayKey strings the user actually marked done.
int currentStreak(Set<String> completedDays, {required DateTime today}) {
  var cursor = DateTime(today.year, today.month, today.day);
  if (!completedDays.contains(dayKey(cursor))) {
    cursor = cursor.subtract(const Duration(days: 1));
    if (!completedDays.contains(dayKey(cursor))) return 0;
  }
  var streak = 0;
  while (completedDays.contains(dayKey(cursor))) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

int longestStreak(Set<String> completedDays) {
  final days =
      completedDays
          .map(DateTime.tryParse)
          .whereType<DateTime>()
          .map((d) => DateTime(d.year, d.month, d.day))
          .toSet()
          .toList()
        ..sort();
  var best = 0, run = 0;
  DateTime? prev;
  for (final day in days) {
    run = (prev != null && day.difference(prev).inDays == 1) ? run + 1 : 1;
    if (run > best) best = run;
    prev = day;
  }
  return best;
}

// ---------------------------------------------------------------------
// Notification digest preference
// ---------------------------------------------------------------------

enum DigestPreference {
  instant('instant', 'Instant', 'Show each notification as it arrives'),
  daily('daily', 'Daily digest', 'Group notifications by day'),
  weekly('weekly', 'Weekly digest', 'Group notifications by week'),
  off('off', 'Off', 'Hide activity notifications (messages still arrive)');

  const DigestPreference(this.key, this.label, this.description);
  final String key;
  final String label;
  final String description;

  static DigestPreference fromKey(String? key) => values.firstWhere(
    (p) => p.key == key,
    orElse: () => DigestPreference.instant,
  );
}

/// Whether a notification of [type] is shown in the activity list
/// under [pref]. Profile-view records always live in "Who viewed",
/// never in the main list. Message notifications are never hidden.
bool notificationVisibleInList({
  required String? type,
  required DigestPreference pref,
}) {
  if (type == 'profile_view') return false;
  if (pref == DigestPreference.off && type != 'message') return false;
  return true;
}

/// Digest bucket label for a notification time under [pref]:
/// 'Today' / 'Yesterday' / date for daily, 'This week' / week-start
/// date for weekly, '' for instant (flat list).
String digestBucket({
  required DateTime at,
  required DateTime now,
  required DigestPreference pref,
}) {
  final day = DateTime(at.year, at.month, at.day);
  final today = DateTime(now.year, now.month, now.day);
  switch (pref) {
    case DigestPreference.instant:
    case DigestPreference.off:
      return '';
    case DigestPreference.daily:
      if (day == today) return 'Today';
      if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
      return dayKey(day);
    case DigestPreference.weekly:
      final weekStart = today.subtract(Duration(days: today.weekday - 1));
      final atWeekStart = day.subtract(Duration(days: day.weekday - 1));
      if (atWeekStart == weekStart) return 'This week';
      if (atWeekStart == weekStart.subtract(const Duration(days: 7))) {
        return 'Last week';
      }
      return 'Week of ${dayKey(atWeekStart)}';
  }
}

/// Real counts per notification type for a digest summary line.
/// Unknown types bucket as 'activity'. Never invents entries.
Map<String, int> digestCountsByType(Iterable<String?> types) {
  final counts = <String, int>{};
  for (final t in types) {
    final key = (t == null || t.isEmpty) ? 'activity' : t;
    counts[key] = (counts[key] ?? 0) + 1;
  }
  return counts;
}

// ---------------------------------------------------------------------
// Opt-in leaderboard (real activity only)
// ---------------------------------------------------------------------

class ActivityStats {
  const ActivityStats({
    required this.uid,
    required this.name,
    this.photoUrl,
    required this.optedIn,
    this.posts = 0,
    this.likesReceived = 0,
    this.commentsGiven = 0,
    this.endorsements = 0,
    this.portfolioItems = 0,
    this.completedOrders = 0,
  });
  final String uid;
  final String name;
  final String? photoUrl;
  final bool optedIn;
  final int posts;
  final int likesReceived;
  final int commentsGiven;
  final int endorsements;
  final int portfolioItems;
  final int completedOrders;

  /// Transparent weights, shown in the UI. Completed work and
  /// endorsements weigh most; raw posting weighs least.
  int get score =>
      posts * 2 +
      likesReceived +
      commentsGiven * 2 +
      endorsements * 10 +
      portfolioItems * 5 +
      completedOrders * 20;

  bool get hasActivity => score > 0;
}

/// Ranked leaderboard: opted-in members with real activity only,
/// score desc, name asc as the deterministic tie-break. Members who
/// did not opt in never appear, whatever their activity.
List<({ActivityStats stats, int rank})> rankLeaderboard(
  Iterable<ActivityStats> all, {
  int limit = 20,
}) {
  final eligible = all.where((s) => s.optedIn && s.hasActivity).toList()
    ..sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.name.compareTo(b.name);
    });
  return [
    for (var i = 0; i < eligible.length && i < limit; i++)
      (stats: eligible[i], rank: i + 1),
  ];
}

// ---------------------------------------------------------------------
// Onboarding checklist + profile-complete badge
// ---------------------------------------------------------------------

class ChecklistItem {
  const ChecklistItem({
    required this.key,
    required this.label,
    required this.done,
    required this.route,
  });
  final String key;
  final String label;
  final bool done;

  /// App route that completes this item.
  final String route;
}

/// Checklist derived only from the user's real profile/activity.
List<ChecklistItem> onboardingChecklist({
  required bool hasPhoto,
  required bool hasAbout,
  required bool hasSkills,
  required bool hasPortfolioItem,
  required bool hasPost,
  required bool followsSomeone,
  required bool hasEndorsement,
  required bool discoverable,
}) => [
  ChecklistItem(
    key: 'photo',
    label: 'Add a profile photo',
    done: hasPhoto,
    route: 'edit_profile',
  ),
  ChecklistItem(
    key: 'about',
    label: 'Write your about section',
    done: hasAbout,
    route: 'edit_profile',
  ),
  ChecklistItem(
    key: 'skills',
    label: 'List your skills',
    done: hasSkills,
    route: 'edit_profile',
  ),
  ChecklistItem(
    key: 'portfolio',
    label: 'Add a portfolio project',
    done: hasPortfolioItem,
    route: 'add_portfolio_project',
  ),
  ChecklistItem(
    key: 'post',
    label: 'Share your first post',
    done: hasPost,
    route: 'create_post',
  ),
  ChecklistItem(
    key: 'follow',
    label: 'Follow someone in your field',
    done: followsSomeone,
    route: 'people_discovery',
  ),
  ChecklistItem(
    key: 'endorsement',
    label: 'Earn a skill endorsement',
    done: hasEndorsement,
    route: 'connections',
  ),
  ChecklistItem(
    key: 'discoverable',
    label: 'Keep your profile discoverable',
    done: discoverable,
    route: 'settings',
  ),
];

int checklistPercent(List<ChecklistItem> items) => items.isEmpty
    ? 0
    : (items.where((i) => i.done).length * 100 / items.length).round();

/// Badge earned purely by checklist completion; null below 50% so
/// nobody is badged for an empty profile.
String? profileBadge(int percent) {
  if (percent >= 100) return 'Profile Complete';
  if (percent >= 75) return 'Almost There';
  if (percent >= 50) return 'Getting Started';
  return null;
}
