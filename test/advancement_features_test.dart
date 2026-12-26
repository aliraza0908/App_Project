import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/ai/smart_helper.dart';
import 'package:talaash_app/features/messages/data/models/message_model.dart';
import 'package:talaash_app/features/messages/domain/entities/chat.dart';

void main() {
  group('Real-time chat typing indicator', () {
    final now = DateTime(2026, 12, 24, 12);

    ChatThread thread(Map<String, DateTime> typing) => ChatThread(
          id: 'a_b',
          participantIds: const ['a', 'b'],
          participantNames: const {'a': 'Ali', 'b': 'Sara'},
          typing: typing,
        );

    test('fresh typing timestamp from the other side shows typing', () {
      final t = thread({'b': now.subtract(const Duration(seconds: 2))});
      expect(t.otherTyping('a', now: now), isTrue);
    });

    test('stale typing timestamp expires (no stuck indicator)', () {
      final t = thread({'b': now.subtract(const Duration(seconds: 30))});
      expect(t.otherTyping('a', now: now), isFalse);
    });

    test('my own typing never shows as the other person typing', () {
      final t = thread({'a': now});
      expect(t.otherTyping('a', now: now), isFalse);
    });

    test('thread model parses typing timestamps, ignores junk', () {
      final model = ChatThreadModel.fromMap('a_b', {
        'participantIds': ['a', 'b'],
        'participantNames': {'a': 'Ali', 'b': 'Sara'},
        'typing': {
          'b': Timestamp.fromDate(now),
          'a': 'not-a-timestamp',
        },
      });
      expect(model.typing.keys, ['b']);
      expect(model.otherTyping('a', now: now), isTrue);
    });
  });

  group('Skill-based gig recommendations', () {
    test('gig matching more of my skills scores higher, with reasons', () {
      const skills = 'flutter dart firebase';
      final strong = SmartHelper.matchScore(
        gigText: 'Flutter app with Firebase backend',
        skills: skills,
      );
      final weak = SmartHelper.matchScore(
        gigText: 'Logo design for a cafe',
        skills: skills,
      );
      expect(strong.score, greaterThan(weak.score));
      expect(strong.matched, containsAll(['flutter', 'firebase']));
      expect(weak.score, 0);
    });

    test('no skills on profile means no fake match', () {
      final m = SmartHelper.matchScore(gigText: 'Flutter app', skills: '  ');
      expect(m.score, 0);
      expect(m.matched, isEmpty);
    });
  });
}
