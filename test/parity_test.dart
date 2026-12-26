import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/core/config/access_config.dart';
import 'package:talaash_app/core/parity.dart';
import 'package:talaash_app/core/validators.dart';
import 'package:talaash_app/data/member_directory.dart';
import 'package:talaash_app/data/store.dart';

void main() {
  group('strict email (web parity)', () {
    test('accepts real emails', () {
      expect(EmailValidation.validate('a@gmail.com'), isNull);
      expect(
        EmailValidation.validate('fa24-bse-105@students.cuisahiwal.edu.pk'),
        isNull,
      );
    });
    test('rejects fake endings', () {
      expect(EmailValidation.validate('a@gmail.com.com'), isNotNull);
      expect(EmailValidation.validate('a@gmail.cam'), isNotNull);
      expect(EmailValidation.validate('a@gmail.con'), isNotNull);
      expect(EmailValidation.validate('a@.com'), isNotNull);
      expect(EmailValidation.validate('a@@gmail.com'), isNotNull);
      expect(EmailValidation.validate('a@gmail'), isNotNull);
    });
    test('typo suggestion', () {
      expect(EmailValidation.validate('a@gmial.com'), contains('gmail.com'));
    });
  });

  group('student card verification', () {
    test('card route registers with any valid email', () {
      expect(
        AccessConfig.canRegisterAs(
          'student',
          'a@gmail.com',
          verificationMethod: 'student_card',
        ),
        isTrue,
      );
      expect(AccessConfig.canRegisterAs('student', 'a@gmail.com'), isFalse);
    });
    test('pending card cannot interact, approved can', () {
      expect(
        StudentVerification.canInteract('student', 'student_card', 'pending'),
        isFalse,
      );
      expect(
        StudentVerification.canInteract('student', 'student_card', 'rejected'),
        isFalse,
      );
      expect(
        StudentVerification.canInteract('student', 'student_card', 'verified'),
        isTrue,
      );
      expect(StudentVerification.canInteract('client', '', 'none'), isTrue);
    });
    test('badge wording', () {
      expect(
        StudentVerification.badgeLabel('student_card', true),
        'Student verified by student card',
      );
      expect(
        StudentVerification.badgeLabel('university_email', true),
        'Student verified by university email',
      );
      expect(StudentVerification.badgeLabel('student_card', false), '');
    });
    test('roll number format', () {
      expect(StudentVerification.rollNumber('FA24-BSE-105'), isNull);
      expect(StudentVerification.rollNumber(''), isNotNull);
      expect(StudentVerification.rollNumber('a b!'), isNotNull);
    });
    test('pending card hidden from discovery', () {
      expect(
        isDiscoverableStudent({
          'role': 'student',
          'verificationMethod': 'student_card',
          'verificationStatus': 'pending',
        }),
        isFalse,
      );
      expect(
        isDiscoverableStudent({
          'role': 'student',
          'verificationMethod': 'student_card',
          'verificationStatus': 'verified',
        }),
        isTrue,
      );
    });
    test('store blocks post/comment/like/message while pending', () {
      final s = TalaashStore();
      s.role = 'student';
      s.myVerificationMethod = 'student_card';
      s.myVerificationStatus = 'pending';
      expect(s.verificationPending, isTrue);
      expect(s.createPost('hello world', 'Update'), isNotNull);
      expect(s.sendMessage('hi'), isNotNull);
      final p = TPost(1, 'Other', 'text');
      s.toggleLike(p);
      expect(p.likes, 0);
      s.comment(p, 'nice');
      expect(p.comments, isEmpty);
    });
  });

  group('limits + template suggestion', () {
    test('gig limits match web', () {
      expect(GigValidators.title('x' * 121), isNotNull);
      expect(GigValidators.title('x' * 120), isNull);
      expect(GigValidators.price('10000001'), isNotNull);
      expect(GigValidators.description('x' * 3001), isNotNull);
    });
    test('template suggestion uses real fields, no fake numbers', () {
      final client = templateDescription(
        role: 'client',
        company: 'Micro X',
        businessType: 'Startup',
        industry: 'Technology',
        city: 'Sahiwal',
      );
      expect(client, contains('Micro X'));
      expect(client, contains('Sahiwal'));
      final student = templateDescription(
        role: 'student',
        name: 'Ali',
        skills: 'Flutter, AI',
        institute: 'COMSATS',
        degree: 'BS CS',
      );
      expect(student, contains('Flutter, AI'));
      expect(student, isNot(contains('2,400')));
    });
  });
}
