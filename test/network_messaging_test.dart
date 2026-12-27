import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/core/algorithms/network_graph.dart';
import 'package:talaash_app/data/matching.dart';
import 'package:talaash_app/data/people_suggestions.dart';
import 'package:talaash_app/data/store.dart';
import 'package:talaash_app/features/ai/smart_helper.dart';
import 'package:talaash_app/features/messages/domain/entities/chat.dart';

void main() {
  group('NetworkGraph BFS (2nd-degree suggestions)', () {
    // me -> a, me -> b, a -> c, b -> c, a -> d, c -> e
    final graph = NetworkGraph.fromEdges(const [
      ('me', 'a'),
      ('me', 'b'),
      ('a', 'c'),
      ('b', 'c'),
      ('a', 'd'),
      ('c', 'e'),
      ('a', 'c'), // duplicate edge must collapse
      ('me', 'me'), // self-loop dropped
    ]);

    test('BFS degrees are shortest distances', () {
      final degrees = graph.bfsDegrees('me', maxDegree: 3);
      expect(degrees['a'], 1);
      expect(degrees['c'], 2);
      expect(degrees['e'], 3);
      expect(degrees.containsKey('me'), isFalse);
    });

    test('2nd-degree suggestions carry exact mutual counts', () {
      final suggestions = graph.secondDegreeSuggestions('me');
      expect(suggestions.map((s) => s.uid), ['c', 'd']);
      expect(suggestions.first.mutualCount, 2);
      expect(suggestions.first.mutualUids, {'a', 'b'});
      expect(suggestions.last.mutualCount, 1);
      expect(graph.mutualCount('me', 'c'), 2);
    });
  });

  group('TopK heap selection', () {
    test('keeps only the best K, best first', () {
      final result = topK([5, 1, 9, 3, 7, 2, 8], 3, (a, b) => b.compareTo(a));
      expect(result, [9, 8, 7]);
      expect(topK([1, 2], 0, (a, b) => a.compareTo(b)), isEmpty);
    });
  });

  group('Messaging start guard', () {
    test('startChatWith returns false when signed out', () async {
      final store = TalaashStore();
      final member = TMember(1, 'Test', 'student', 1, 0, uid: 'other-uid');
      expect(await store.startChatWith(member), isFalse);
      expect(store.activeChatId, isNull);
    });
  });

  group('Messaging domain', () {
    test('chat id is deterministic for the same pair', () {
      expect(chatIdFor('b-uid', 'a-uid'), 'a-uid_b-uid');
      expect(chatIdFor('a-uid', 'b-uid'), 'a-uid_b-uid');
      expect(() => chatIdFor('x', 'x'), throwsArgumentError);
    });

    test('unread count and read receipts read from the entities', () {
      const thread = ChatThread(
        id: 'a_b',
        participantIds: ['a', 'b'],
        participantNames: {'a': 'A', 'b': 'B'},
        unreadCounts: {'a': 3, 'b': 0},
        blockedBy: ['b'],
      );
      expect(thread.unreadFor('a'), 3);
      expect(thread.isBlocked, isTrue);
      expect(thread.blockedByMe('b'), isTrue);
      const msg = ChatMessage(senderId: 'a', text: 'hi', readBy: ['a', 'b']);
      expect(msg.seenByOther('a'), isTrue);
      expect(msg.isReadBy('b'), isTrue);
    });
  });

  group('SmartHelper guards (on-device)', () {
    test('message validation trims and bounds input', () {
      expect(SmartHelper.validateMessage('  hello  ').cleaned, 'hello');
      expect(SmartHelper.validateMessage('   ').isValid, isFalse);
      expect(SmartHelper.validateMessage('x' * 2001).isValid, isFalse);
      expect(SmartHelper.validateMessage('a' * 40).isValid, isFalse);
    });

    test('rate limiter enforces cooldown and per-minute cap', () {
      final limiter = RateLimiter(
        maxActions: 2,
        window: const Duration(minutes: 1),
        cooldown: const Duration(seconds: 1),
      );
      final t0 = DateTime(2026, 12, 20, 22);
      expect(limiter.tryAcquire(now: t0), isNull);
      expect(limiter.tryAcquire(now: t0), isNotNull); // cooldown
      expect(
        limiter.tryAcquire(now: t0.add(const Duration(seconds: 2))),
        isNull,
      );
      expect(
        limiter.tryAcquire(now: t0.add(const Duration(seconds: 4))),
        isNotNull,
      ); // cap of 2/minute
      expect(
        limiter.tryAcquire(now: t0.add(const Duration(seconds: 61))),
        isNull,
      );
    });

    test('friendly errors never leak raw backend text', () {
      expect(
        SmartHelper.friendlyError(
          Exception('[cloud_firestore/permission-denied] x'),
        ),
        contains('permission'),
      );
      expect(
        SmartHelper.friendlyError(StateError('blocked: nope')),
        contains('blocked'),
      );
    });

    test('shared skills intersect token sets', () {
      expect(SmartHelper.sharedSkills('Flutter, Firebase', 'firebase, UI'), [
        'firebase',
      ]);
    });
  });

  group('People suggestions + search', () {
    TMember member(
      String uid,
      String name,
      String skill, {
      String university = '',
      bool connected = false,
    }) => TMember(
      uid.hashCode,
      name,
      skill,
      5,
      10000,
      uid: uid,
      university: university,
      connected: connected,
    );

    test('suggestions rank mutuals, shared skills and institute', () {
      final members = [
        member('c', 'Cina', 'Flutter Firebase', university: 'COMSATS Sahiwal'),
        member('d', 'Dan', 'Cooking'),
        member('e', 'Ema', 'Flutter', connected: true),
      ];
      final graph = NetworkGraph.fromEdges(const [
        ('me', 'a'),
        ('me', 'b'),
        ('a', 'c'),
        ('b', 'c'),
      ]);
      final out = suggestPeople(
        myUid: 'me',
        mySkills: 'Flutter, Dart',
        myUniversity: 'COMSATS Sahiwal',
        members: members,
        docs: const {},
        graph: graph,
      );
      expect(out.length, 1); // Dan: no signal; Ema: already connected
      expect(out.first.member.uid, 'c');
      expect(out.first.mutualCount, 2);
      expect(out.first.sameInstitute, isTrue);
      expect(out.first.reasons.join(' '), contains('2 mutual connections'));
    });

    test('ranked search matches name, skill and institute tokens', () {
      final people = [
        member('1', 'Ali Raza', 'Flutter', university: 'COMSATS'),
        member('2', 'Sara Khan', 'Design', university: 'COMSATS'),
        member('3', 'Aliyan', 'Cooking'),
      ];
      final bySkill = rankPeopleSearch(
        query: 'flutter comsats',
        people: people,
        docs: const {},
      );
      expect(bySkill.map((m) => m.uid), ['1']);
      final byName = rankPeopleSearch(
        query: 'ali',
        people: people,
        docs: const {},
      );
      expect(byName.first.name, 'Ali Raza');
    });
  });

  group('Talent matching top-K', () {
    test('limit returns best matches and dedupes candidates', () {
      final project = TProject(
        1,
        'Flutter dashboard',
        'Development',
        20000,
        'Firebase app',
        'Client',
      );
      final candidates = [
        TMember(1, 'Writer', 'Copywriting', 4, 5000, uid: 'w'),
        TMember(2, 'Dev', 'Flutter Firebase', 5, 15000, uid: 'd'),
        TMember(3, 'Dev copy', 'Flutter Firebase', 5, 15000, uid: 'd'),
        TMember(4, 'Web dev', 'Web development', 3, 18000, uid: 'web'),
      ];
      final matches = recommendTalent(project, candidates, limit: 2);
      expect(matches.length, 2);
      expect(matches.first.member.uid, 'd');
      expect(matches.map((m) => m.member.uid).toSet().length, 2);
    });
  });
}
