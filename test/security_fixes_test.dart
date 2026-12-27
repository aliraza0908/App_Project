import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/data/follower_throttle.dart';
import 'package:talaash_app/features/media/data/student_card_storage.dart';
import 'package:talaash_app/features/media/domain/media_repository.dart';

/// Security fixes: private student cards, opportunity create
/// guards, follower-notification throttle + mute. Rules assertions
/// read the shipped rules files so a regression in the text that
/// gets published fails here (no emulator in this repo; live rules
/// publish is still a manual Firebase Console step).
void main() {
  group('StudentCardPath', () {
    test('canonical private path per user and extension', () {
      expect(
        StudentCardPath.forUser('uid1', 'My Card.JPG'),
        'student-cards/uid1/card.jpg',
      );
      expect(
        StudentCardPath.forUser('uid1', 'scan.png'),
        'student-cards/uid1/card.png',
      );
      expect(
        () => StudentCardPath.forUser('uid1', 'card.pdf'),
        throwsA(isA<MediaException>()),
      );
      expect(
        () => StudentCardPath.forUser('uid1', 'card'),
        throwsA(isA<MediaException>()),
      );
    });

    test('path is valid only for its own uid', () {
      expect(
        StudentCardPath.isValidFor('uid1', 'student-cards/uid1/card.jpg'),
        isTrue,
      );
      expect(
        StudentCardPath.isValidFor('uid1', 'student-cards/uid2/card.jpg'),
        isFalse,
      );
      expect(
        StudentCardPath.isValidFor(
          'uid1',
          'https://res.cloudinary.com/x/card.jpg',
        ),
        isFalse,
      );
      expect(
        StudentCardPath.isValidFor('uid1', 'student-cards/uid1/other.jpg'),
        isFalse,
      );
      expect(
        StudentCardPath.isValidFor('uid1', 'student-cards/uid1/card.exe'),
        isFalse,
      );
    });

    test('validate enforces 5 MB and real image bytes', () {
      final jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]);
      expect(
        StudentCardPath.validate('uid1', jpeg, 'card.jpg'),
        'student-cards/uid1/card.jpg',
      );
      final renamed = Uint8List.fromList('not an image'.codeUnits);
      expect(
        () => StudentCardPath.validate('uid1', renamed, 'card.jpg'),
        throwsA(isA<MediaException>()),
      );
      final big = Uint8List(StudentCardPath.maxBytes + 1)
        ..[0] = 0xFF
        ..[1] = 0xD8
        ..[2] = 0xFF;
      expect(
        () => StudentCardPath.validate('uid1', big, 'card.jpg'),
        throwsA(isA<MediaException>()),
      );
    });
  });

  group('FollowerThrottle', () {
    test('max 3 per follower per day, muted and author excluded', () {
      final allowed = FollowerThrottle.allowed(
        authorId: 'author',
        followerIds: ['a', 'b', 'c', 'author', 'muted'],
        mutedFollowerIds: {'muted'},
        countsToday: {'a': 3, 'b': 2, 'c': 0, 'muted': 0},
      );
      expect(allowed, ['b', 'c']);
    });

    test('incremented counts only the notified followers', () {
      expect(FollowerThrottle.incremented({'a': 3, 'b': 2}, ['b', 'c']), {
        'a': 3,
        'b': 3,
        'c': 1,
      });
    });

    test('day key is the local calendar day', () {
      expect(FollowerThrottle.dayKey(DateTime(2026, 12, 5)), '2026-12-05');
    });
  });

  group('Published rules text', () {
    final firestore = File('firestore.rules').readAsStringSync();
    final storage = File('storage.rules').readAsStringSync();

    test('storage: student cards owner+admin read, image <=5MB', () {
      final block = storage.substring(
        storage.indexOf('match /student-cards/{userId}/{fileName}'),
      );
      expect(block, contains('request.auth.uid == userId || isAdmin()'));
      expect(block, contains('request.resource.size <= 5 * 1024 * 1024'));
      expect(
        block,
        contains("request.resource.contentType.matches('image/.*')"),
      );
      expect(block, isNot(contains('allow read: if request.auth != null;')));
    });

    test('firestore: card path prefix must equal uid, no new card URL', () {
      expect(firestore, contains("'student-cards/' + userId"));
      // Create rejects any card URL/path; owner update may only keep
      // or remove a legacy URL, never write a new one.
      expect(
        firestore,
        contains("request.resource.data.get('studentCardUrl', '') == ''"),
      );
      expect(
        firestore,
        contains(
          "request.resource.data.get('studentCardUrl', '')\n"
          "              == resource.data.get('studentCardUrl', '')",
        ),
      );
    });

    test('opportunities: only approved company or admin can create', () {
      final start = firestore.indexOf('match /opportunities/{opportunityId}');
      final block = firestore.substring(
        start,
        firestore.indexOf('match /applications/', start),
      );
      // Company create: publishable (approved, not pending/rejected
      // company) + client role + pending status.
      expect(block, contains('allow create: if canPublish()'));
      expect(block, contains("myRole() == 'client'"));
      expect(block, contains("request.resource.data.status == 'pending'"));
      // Admin create is the only other create path — a student
      // (neither client nor admin) matches neither allow.
      expect(block, contains('allow create: if isAdmin()'));
      expect('allow create'.allMatches(block).length, 2);
      // canPublish excludes pending/rejected companies.
      expect(firestore, contains("data.get('companyStatus', 'approved')"));
      expect(firestore, contains("in ['pending', 'rejected']"));
    });

    test('follows: follower may change only the muted flag', () {
      final start = firestore.indexOf('match /follows/{followId}');
      final block = firestore.substring(start, start + 1200);
      expect(block, contains("changedOnly(['muted', 'updatedAt'])"));
      expect(block, contains('resource.data.followerId == request.auth.uid'));
    });
  });
}
