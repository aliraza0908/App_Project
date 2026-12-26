import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/retention/domain/retention_logic.dart';

void main() {
  final now = DateTime(2026, 12, 25, 12);

  group('daily feed reasons', () {
    test('only true facts become reasons', () {
      final reasons = feedReasonsFor(
        postText: 'Built a Flutter app with Firebase',
        postKind: 'Project',
        authorName: 'Ayesha',
        authorId: 'u2',
        createdAt: now.subtract(const Duration(hours: 2)),
        likes: 1,
        commentCount: 0,
        mySkillsText: 'Flutter, Dart',
        followingIds: {'u2'},
        myUid: 'me',
        now: now,
      );
      final labels = reasons.map((r) => r.label).toList();
      expect(labels, contains('You follow Ayesha'));
      expect(labels, contains('Matches your skill: Flutter'));
      expect(labels, contains('Project showcase'));
      expect(labels, contains('Posted in the last 24 hours'));
      expect(labels.any((l) => l.contains('liked')), isFalse);
    });

    test('no follow/skill fact means no invented reason', () {
      final reasons = feedReasonsFor(
        postText: 'Hello everyone',
        postKind: 'Update',
        authorName: 'Stranger',
        authorId: 'u9',
        createdAt: now.subtract(const Duration(days: 30)),
        likes: 0,
        commentCount: 0,
        mySkillsText: 'Flutter',
        followingIds: const {},
        myUid: 'me',
        now: now,
      );
      expect(reasons, isEmpty);
    });

    test('rankDailyFeed drops reasonless posts, orders by score', () {
      final posts = [
        (id: 'old', at: now.subtract(const Duration(days: 30))),
        (id: 'followed', at: now.subtract(const Duration(days: 2))),
        (id: 'fresh', at: now),
      ];
      final ranked = rankDailyFeed(
        posts,
        reasonsOf: (p) => switch (p.id) {
          'followed' => const [FeedReason('You follow X', 40)],
          'fresh' => const [FeedReason('Posted in the last 24 hours', 15)],
          _ => const [],
        },
        createdAtOf: (p) => p.at,
      );
      expect(ranked.map((p) => p.id), ['followed', 'fresh']);
    });
  });

  group('who viewed', () {
    test('aggregates real viewers, dedupes days, drops self', () {
      final viewers = aggregateViewers([
        (viewerId: 'me', viewerName: 'Me', viewerPhoto: null, at: now),
        (
          viewerId: 'u2',
          viewerName: 'Ayesha',
          viewerPhoto: null,
          at: now.subtract(const Duration(days: 1)),
        ),
        (viewerId: 'u2', viewerName: 'Ayesha', viewerPhoto: null, at: now),
        (
          viewerId: 'u3',
          viewerName: 'Bilal',
          viewerPhoto: null,
          at: now.subtract(const Duration(hours: 1)),
        ),
      ], myUid: 'me');
      expect(viewers.length, 2);
      expect(viewers.first.viewerId, 'u2');
      expect(viewers.first.viewDays, 2);
    });
  });

  group('endorsements by connections', () {
    String? reason({
      bool connection = true,
      String skill = 'Flutter',
      bool already = false,
      String target = 'u2',
    }) => endorsementBlockReason(
      endorserId: 'me',
      targetId: target,
      skill: skill,
      targetSkillsText: 'Flutter, Firebase',
      isConnection: connection,
      alreadyEndorsedOrOffered: already,
    );

    test('connection + listed skill is allowed', () {
      expect(reason(), isNull);
    });
    test('non-connection, self, unlisted and duplicate are blocked', () {
      expect(reason(connection: false), isNotNull);
      expect(reason(target: 'me'), isNotNull);
      expect(reason(skill: 'Rust'), isNotNull);
      expect(reason(already: true), isNotNull);
    });
    test('grouping counts approved only', () {
      final grouped = endorsementsBySkill([
        (skill: 'Flutter', endorserName: 'A', status: 'approved'),
        (skill: 'Flutter', endorserName: 'B', status: 'pending'),
        (skill: 'Dart', endorserName: 'C', status: 'approved'),
      ]);
      expect(grouped.first.skill, 'Dart'); // tie -> alphabetical
      expect(grouped.map((g) => g.count), [1, 1]);
    });
  });

  group('weekly top showcase', () {
    test('only recent Project posts with real engagement', () {
      final posts = [
        (id: 'top', kind: 'Project', likes: 3, comments: 2, at: now),
        (id: 'zero', kind: 'Project', likes: 0, comments: 0, at: now),
        (
          id: 'old',
          kind: 'Project',
          likes: 99,
          comments: 99,
          at: now.subtract(const Duration(days: 8)),
        ),
        (id: 'update', kind: 'Update', likes: 50, comments: 50, at: now),
        (id: 'second', kind: 'Project', likes: 5, comments: 0, at: now),
      ];
      final top = weeklyTopShowcase(
        posts,
        kindOf: (p) => p.kind,
        likesOf: (p) => p.likes,
        commentCountOf: (p) => p.comments,
        createdAtOf: (p) => p.at,
        now: now,
      );
      expect(top.map((p) => p.id), ['top', 'second']);
    });
  });

  group('daily prompt + streak', () {
    test('prompt is deterministic per day and uses my skill', () {
      final a = dailyPrompt(day: now, mySkillsText: 'Flutter, Dart');
      final b = dailyPrompt(
        day: DateTime(2026, 12, 25, 23),
        mySkillsText: 'Flutter',
      );
      expect(a, b);
      expect(a, contains('Flutter'));
      final tomorrow = dailyPrompt(
        day: now.add(const Duration(days: 1)),
        mySkillsText: 'Flutter',
      );
      expect(tomorrow, isNot(a));
    });

    test('streak counts consecutive self-marked days only', () {
      final days = {'2026-12-23', '2026-12-24', '2026-12-25'};
      expect(currentStreak(days, today: now), 3);
      // Today not done yet: streak still alive from yesterday.
      expect(currentStreak({'2026-12-24'}, today: now), 1);
      expect(currentStreak({'2026-12-20'}, today: now), 0);
      expect(currentStreak(const {}, today: now), 0);
      expect(longestStreak({'2026-12-01', '2026-12-02', '2026-12-05'}), 2);
    });
  });

  group('digest preference', () {
    test('profile views never in list; off hides activity not messages', () {
      expect(
        notificationVisibleInList(
          type: 'profile_view',
          pref: DigestPreference.instant,
        ),
        isFalse,
      );
      expect(
        notificationVisibleInList(type: 'like', pref: DigestPreference.off),
        isFalse,
      );
      expect(
        notificationVisibleInList(type: 'message', pref: DigestPreference.off),
        isTrue,
      );
    });

    test('buckets for daily and weekly', () {
      expect(
        digestBucket(at: now, now: now, pref: DigestPreference.daily),
        'Today',
      );
      expect(
        digestBucket(
          at: now.subtract(const Duration(days: 1)),
          now: now,
          pref: DigestPreference.daily,
        ),
        'Yesterday',
      );
      expect(
        digestBucket(at: now, now: now, pref: DigestPreference.weekly),
        'This week',
      );
      expect(
        digestBucket(at: now, now: now, pref: DigestPreference.instant),
        '',
      );
      expect(DigestPreference.fromKey('bogus'), DigestPreference.instant);
    });
  });

  group('opt-in leaderboard', () {
    test('only opted-in members with real activity rank', () {
      final ranked = rankLeaderboard([
        const ActivityStats(
          uid: 'a',
          name: 'Ayesha',
          optedIn: true,
          posts: 2,
          endorsements: 1,
        ),
        const ActivityStats(
          uid: 'b',
          name: 'Bilal',
          optedIn: false,
          posts: 100,
          endorsements: 100,
        ),
        const ActivityStats(uid: 'c', name: 'Chen', optedIn: true),
        const ActivityStats(
          uid: 'd',
          name: 'Dua',
          optedIn: true,
          portfolioItems: 2,
        ),
      ]);
      expect(ranked.map((e) => e.stats.uid), ['a', 'd']);
      expect(ranked.first.rank, 1);
      expect(ranked.first.stats.score, 14);
    });
  });

  group('checklist + badge', () {
    test('percent and badge from real completion only', () {
      final items = onboardingChecklist(
        hasPhoto: true,
        hasAbout: true,
        hasSkills: true,
        hasPortfolioItem: true,
        hasPost: false,
        followsSomeone: false,
        hasEndorsement: false,
        discoverable: true,
      );
      expect(checklistPercent(items), 63);
      expect(profileBadge(63), 'Getting Started');
      expect(profileBadge(100), 'Profile Complete');
      expect(profileBadge(10), isNull);
    });
  });
}
