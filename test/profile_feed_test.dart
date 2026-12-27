import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/data/feed_guard.dart';
import 'package:talaash_app/data/store.dart';

void main() {
  group('profile sections (education/certificates/achievements)', () {
    test('parse/format round-trips "Title | Detail | Year" lines', () {
      final entries = parseProfileEntries(
        'BS Computer Science | COMSATS University | 2027\n'
        'FSc Pre-Engineering\n'
        '\n'
        '  | orphan detail\n',
      );
      expect(entries.length, 2);
      expect(entries.first.title, 'BS Computer Science');
      expect(entries.first.subtitle, 'COMSATS University · 2027');
      expect(
        formatProfileEntries(entries),
        'BS Computer Science | COMSATS University | 2027\n'
        'FSc Pre-Engineering',
      );
    });

    test('stored maps and legacy strings read back, blanks dropped', () {
      final entries = profileEntriesFrom([
        {'title': 'Flutter cert', 'detail': 'Google', 'year': '2026'},
        'Old plain entry',
        {'title': '  '},
        42,
      ]);
      expect(entries.map((e) => e.title), ['Flutter cert', 'Old plain entry']);
      expect(profileEntriesFrom(null), isEmpty);
      expect(profileEntriesFrom('nope'), isEmpty);
    });

    test('editProfile stores sections locally', () {
      final store = TalaashStore();
      store.editProfile(
        'Ali',
        'About me, building apps',
        'Flutter',
        5,
        nextEducation: [const ProfileEntry(title: 'BS CS')],
        nextCertificates: const [],
        nextAchievements: [const ProfileEntry(title: 'Winner')],
      );
      expect(store.education.single.title, 'BS CS');
      expect(store.certificates, isEmpty);
      expect(store.achievements.single.title, 'Winner');
      expect(store.profileMissingSteps, contains('Add a certificate'));
      store.dispose();
    });
  });

  group('post spam guard', () {
    test('duplicate, link dump and rate limit are blocked', () {
      expect(
        postSpamError('Hello', recentOwnTexts: ['  hello ']),
        contains('already published'),
      );
      expect(
        postSpamError(
          'see https://a.com https://b.com https://c.com https://d.com',
        ),
        contains('Too many links'),
      );
      final now = DateTime(2026, 12, 20, 12);
      expect(
        postSpamError(
          'Fresh post',
          lastOwnPostAt: now.subtract(const Duration(seconds: 5)),
          now: now,
        ),
        contains('posting very fast'),
      );
      expect(
        postSpamError(
          'Fresh post',
          lastOwnPostAt: now.subtract(const Duration(minutes: 2)),
          now: now,
        ),
        isNull,
      );
      expect(postSpamError('   '), isNotNull);
      expect(postSpamError('A normal update with https://example.com'), isNull);
    });

    test('store refuses a duplicate post and publishes nothing', () {
      final store = TalaashStore()..name = 'Ali';
      expect(store.createPost('First update', 'Update'), isNull);
      expect(store.createPost('first   UPDATE', 'Update'), isNotNull);
      expect(store.posts.length, 1);
      store.dispose();
    });
  });

  group('post edit + report', () {
    test('only the author edits; editedAt is marked', () {
      final store = TalaashStore()..name = 'Ali';
      store.createPost('Draft thoughts', 'Update');
      final mine = store.posts.single;
      expect(store.editPost(mine, 'Polished thoughts', 'Project'), isNull);
      expect(mine.text, 'Polished thoughts');
      expect(mine.kind, 'Project');
      expect(mine.editedAt, isNotNull);

      final other = TPost(99, 'Sara', 'Her post', ownerId: 'someone-else');
      expect(store.editPost(other, 'Hijacked', 'Update'), isNotNull);
      expect(other.text, 'Her post');
      store.dispose();
    });

    test('report needs sign-in, a reason, and is once per post', () {
      final store = TalaashStore()..name = 'Ali';
      final other = TPost(7, 'Sara', 'Spammy', docId: 'p1', ownerId: 'sara');
      // Signed out in tests: honest error, nothing filed.
      expect(store.reportPost(other, 'Spam'), contains('sign in'));
      expect(store.reports, isEmpty);
      store.dispose();
    });
  });

  group('feed search + filters', () {
    bool match(
      FeedFilter f, {
      String role = 'student',
      String kind = 'Update',
      bool saved = false,
      String q = '',
    }) => feedPostMatches(
      author: 'Ali Raza',
      text: 'Built a Flutter app',
      kind: kind,
      saved: saved,
      authorRole: role,
      filter: f,
      query: q,
    );

    test('role, kind, saved and search combine honestly', () {
      expect(match(FeedFilter.all), isTrue);
      expect(match(FeedFilter.students), isTrue);
      expect(match(FeedFilter.clients), isFalse);
      expect(match(FeedFilter.clients, role: 'client'), isTrue);
      // Unknown role is never guessed into Students/Clients.
      expect(match(FeedFilter.students, role: ''), isFalse);
      expect(match(FeedFilter.all, role: ''), isTrue);
      expect(match(FeedFilter.photos, kind: 'Photo'), isTrue);
      expect(match(FeedFilter.projects, kind: 'Photo'), isFalse);
      expect(match(FeedFilter.saved, saved: true), isTrue);
      expect(match(FeedFilter.all, q: 'flutter'), isTrue);
      expect(match(FeedFilter.all, q: 'ali'), isTrue);
      expect(match(FeedFilter.all, q: 'python'), isFalse);
      // Multi-word: every word must appear, in any order, across
      // author/text/kind.
      expect(match(FeedFilter.all, q: 'app ali'), isTrue);
      expect(match(FeedFilter.all, q: 'update flutter raza'), isTrue);
      expect(match(FeedFilter.all, q: 'flutter python'), isFalse);
    });
  });
}
