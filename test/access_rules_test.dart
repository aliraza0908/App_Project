import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/core/config/access_config.dart';

void main() {
  group('Student university email rule', () {
    test('accepts .edu.pk addresses', () {
      expect(AccessConfig.isUniversityEmail('ali@cuisahiwal.edu.pk'), isTrue);
      expect(AccessConfig.isUniversityEmail('a.b@student.nust.edu.pk'), isTrue);
      expect(AccessConfig.isUniversityEmail('ALI@COMSATS.EDU.PK'), isTrue);
    });
    test('rejects personal and lookalike addresses', () {
      expect(AccessConfig.isUniversityEmail('ali@gmail.com'), isFalse);
      expect(AccessConfig.isUniversityEmail('ali@edu.pk.evil.com'), isFalse);
      expect(AccessConfig.isUniversityEmail('ali@fakeedu.pk'), isFalse);
      expect(AccessConfig.isUniversityEmail('ali@university.edu'), isFalse);
      expect(AccessConfig.isUniversityEmail('not-an-email'), isFalse);
    });
    test('students need .edu.pk, clients may use any email', () {
      expect(AccessConfig.canRegisterAs('student', 'ali@gmail.com'), isFalse);
      expect(
        AccessConfig.canRegisterAs('student', 'ali@cuisahiwal.edu.pk'),
        isTrue,
      );
      expect(AccessConfig.canRegisterAs('client', 'ali@gmail.com'), isTrue);
      expect(AccessConfig.canRegisterAs('admin', 'ali@gmail.com'), isTrue);
    });
    test('error message is the agreed professional wording', () {
      expect(
        AccessConfig.studentEmailError,
        'Students must register with their university email (.edu.pk)',
      );
    });
  });

  group('Admin allowlist', () {
    test('matches listed emails case-insensitively', () {
      const list = ['Admin@Example.com', ' second@example.com '];
      expect(AccessConfig.isAdminEmail('admin@example.com', list), isTrue);
      expect(AccessConfig.isAdminEmail('second@example.com', list), isTrue);
      expect(AccessConfig.isAdminEmail('other@example.com', list), isFalse);
    });
    test('ships with an empty placeholder allowlist', () {
      expect(AccessConfig.adminEmailAllowlist, isEmpty);
      expect(AccessConfig.isAdminEmail('anyone@example.com'), isFalse);
    });
  });
}
