import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/core/parity.dart';
import 'package:talaash_app/data/store.dart';

void main() {
  group('admin rejection reason select', () {
    test('a reason must be selected', () {
      expect(VerificationRejection.error(null, 'note'), isNotNull);
      expect(VerificationRejection.error('Made up reason', ''), isNotNull);
      expect(VerificationRejection.compose(null, ''), isNull);
    });
    test('fixed reasons compose as-is, note appended when given', () {
      expect(
        VerificationRejection.compose(VerificationRejection.blurryPhoto, ''),
        'Blurry photo',
      );
      expect(
        VerificationRejection.compose(
          VerificationRejection.rollMismatch,
          'card says 106',
        ),
        'Roll number does not match — card says 106',
      );
    });
    test('Other requires a note', () {
      expect(
        VerificationRejection.error(VerificationRejection.other, '  '),
        isNotNull,
      );
      expect(
        VerificationRejection.compose(
          VerificationRejection.other,
          'card is a photocopy',
        ),
        'Other: card is a photocopy',
      );
    });
    test('store refuses a rejection without a reason', () async {
      final s = TalaashStore();
      final m = TMember(1, 'Student', 'skill', 1, 0, uid: 'u1');
      await expectLater(s.adminSetVerified(m, false), throwsStateError);
      expect(await s.adminApproveVerifications(const []), 0);
    });
  });

  group('unique institute + roll claim', () {
    test('normalization collapses case, spacing and separators', () {
      expect(
        RollClaim.claimId('COMSATS  Sahiwal', 'FA24-BSE-105'),
        RollClaim.claimId('comsats sahiwal', 'fa24bse105'),
      );
      expect(
        RollClaim.claimId('COMSATS University, Sahiwal', 'FA24/BSE/105'),
        'comsats-university-sahiwal__fa24bse105',
      );
    });
    test('different institute or roll is a different claim', () {
      expect(
        RollClaim.claimId('COMSATS Sahiwal', 'FA24-BSE-105'),
        isNot(RollClaim.claimId('COMSATS Lahore', 'FA24-BSE-105')),
      );
      expect(
        RollClaim.claimId('COMSATS Sahiwal', 'FA24-BSE-105'),
        isNot(RollClaim.claimId('COMSATS Sahiwal', 'FA24-BSE-106')),
      );
    });
    test('blank pair cannot be claimed', () {
      expect(RollClaim.claimId('', 'FA24-BSE-105'), isNull);
      expect(RollClaim.claimId('COMSATS Sahiwal', '---'), isNull);
    });
  });

  group('pending student browse-only', () {
    test('pending, rejected and withdrawn card accounts cannot interact', () {
      for (final status in ['pending', 'rejected', 'none']) {
        expect(
          StudentVerification.canInteract('student', 'student_card', status),
          isFalse,
          reason: status,
        );
      }
      expect(
        StudentVerification.canInteract('student', 'student_card', 'verified'),
        isTrue,
      );
    });
    test('store locks post, message and apply while pending', () async {
      final s = TalaashStore()
        ..role = 'student'
        ..myVerificationMethod = 'student_card'
        ..myVerificationStatus = 'pending';
      expect(s.canInteract, isFalse);
      expect(s.postPublishError('hello world'), isNotNull);
      expect(s.createPost('hello world', 'Update'), isNotNull);
      expect(s.sendMessage('hi'), isNotNull);
      final project = TProject(1, 'Title', 'Development', 1000, 'desc', 'C');
      expect(await s.apply(project, 'please'), isFalse);
    });
  });

  group('admin queue oldest first', () {
    test('earlier request sorts first, legacy falls back to account age', () {
      final older = DateTime(2026, 12, 20);
      final newer = DateTime(2026, 12, 24);
      expect(
        verificationQueueOrder(older, null, 'b', newer, null, 'a'),
        lessThan(0),
      );
      expect(
        verificationQueueOrder(null, older, 'b', newer, null, 'a'),
        lessThan(0),
      );
      expect(
        verificationQueueOrder(null, null, 'a', newer, null, 'b'),
        greaterThan(0),
      );
    });
  });

  group('firestore.rules approval gates', () {
    final rules = File('firestore.rules').readAsStringSync();
    test('rollClaims are create-only, owner-bound, id recomputed', () {
      expect(rules, contains('match /rollClaims/{claimId}'));
      expect(rules, contains('function rollClaimOk'));
      expect(rules, contains('existsAfter'));
      expect(rules, contains('allow update: if false;'));
    });
    test('withdrawn card stays browse-only in rules', () {
      expect(
        rules,
        contains("data.get('verificationMethod', '') == 'student_card'"),
      );
      expect(
        rules,
        contains("data.get('verificationStatus', '') != 'verified'"),
      );
    });
    test('admin reject requires a selected reason', () {
      expect(rules, contains('Blurry photo|Old or expired card'));
      expect(rules, contains('Other: .+'));
    });
    test('post, message and application creates need canInteract', () {
      // posts create, applications create, chat + message create,
      // follows and endorsements create.
      expect(
        'allow create: if canInteract()'.allMatches(rules).length,
        greaterThanOrEqualTo(6),
      );
    });
    test('ownership: only author/owner edits or deletes content', () {
      expect(rules, contains('resource.data.authorId == request.auth.uid'));
      expect(rules, contains('resource.data.ownerId == request.auth.uid'));
      expect(rules, contains('allow delete: if isOwner(userId) || isAdmin();'));
    });
  });
}
