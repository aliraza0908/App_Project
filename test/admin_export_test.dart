import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/admin/domain/admin_export.dart';

void main() {
  final users = <Map<String, dynamic>>[
    {
      '_id': 'u1',
      'name': 'Ayesha Khan',
      'email': 'ayesha@uni.edu.pk',
      'phone': '03001234567',
      'showPhone': false,
      'role': 'student',
      'university': 'COMSATS, Sahiwal',
      'degree': 'BS CS',
      'semester': 5,
      'rollNumber': 'SP23-BCS-001',
      'verificationMethod': 'student_card',
      'verificationStatus': 'verified',
      'verified': true,
      'companyStatus': 'not_required',
      'city': 'Sahiwal',
      'cgpa': 3.5,
      'skills': 'Flutter, Dart',
      'studentCardUrl': 'https://example.com/card.jpg',
      'studentCardPath': 'student-cards/u1/card.jpg',
      'createdAt': '2026-12-01T00:00:00.000Z',
    },
    {
      '_id': 'u2',
      'name': 'Bilal "B" Ahmed',
      'email': 'bilal@shop.pk',
      'phone': '',
      'role': 'client',
      'company': 'Bilal Traders',
      'companyStatus': 'pending',
      'verificationStatus': 'none',
    },
  ];

  group('csv', () {
    test('escapes commas, quotes and newlines', () {
      expect(csvEscape('a,b'), '"a,b"');
      expect(csvEscape('say "hi"'), '"say ""hi"""');
      expect(csvEscape('line1\nline2'), '"line1\nline2"');
      expect(csvEscape('plain'), 'plain');
      expect(csvEscape(null), '');
    });

    test('toCsv writes header + rows', () {
      final csv = toCsv(
        ['name', 'city'],
        [
          {'name': 'Ayesha', 'city': 'Sahiwal, PK'},
        ],
      );
      expect(csv, 'name,city\nAyesha,"Sahiwal, PK"\n');
    });
  });

  group('anonymize', () {
    test('hashes deterministically, empty stays empty', () {
      expect(anonymizeValue(''), '');
      expect(anonymizeValue(null), '');
      expect(
        anonymizeValue('Ayesha@Uni.edu.pk'),
        anonymizeValue('ayesha@uni.edu.pk'),
      );
      expect(anonymizeValue('a@b.pk'), startsWith('sha256:'));
      expect(anonymizeValue('a@b.pk'), isNot(contains('a@b.pk')));
    });
  });

  group('user export', () {
    test('full export keeps admin fields, never card data', () {
      final rows = userExportRows(users, anonymized: false);
      expect(rows.first['email'], 'ayesha@uni.edu.pk');
      expect(rows.first['phone'], '03001234567');
      expect(rows.first['rollNumber'], 'SP23-BCS-001');
      final csv = toCsv(userExportColumns, rows);
      expect(csv, isNot(contains('studentCard')));
      expect(csv, isNot(contains('example.com/card.jpg')));
      expect(csv, isNot(contains('student-cards/')));
      expect(csv, contains('"COMSATS, Sahiwal"'));
    });

    test('anonymized export hashes identifiers, keeps analysis fields', () {
      final rows = userExportRows(users, anonymized: true);
      final row = rows.first;
      expect(row['email'], startsWith('sha256:'));
      expect(row.containsKey('phone'), isFalse);
      expect(row['rollNumber'], startsWith('sha256:'));
      expect(row['name'], startsWith('sha256:'));
      expect(row['uid'], startsWith('sha256:'));
      expect(row['role'], 'student');
      expect(row['university'], 'COMSATS, Sahiwal');
      expect(row['verificationStatus'], 'verified');
      final json = toJsonExport(rows);
      expect(json, isNot(contains('ayesha@uni.edu.pk')));
      expect(json, isNot(contains('03001234567')));
      expect(json, isNot(contains('SP23-BCS-001')));
      expect(jsonDecode(json), hasLength(2));
    });
  });

  group('application + opportunity export', () {
    final applications = <Map<String, dynamic>>[
      {
        '_id': 'a1',
        'targetType': 'opportunity',
        'targetId': 'o1',
        'targetTitle': 'Summer Internship',
        'applicantId': 'u1',
        'applicantName': 'Ayesha Khan',
        'ownerId': 'u2',
        'status': 'Pending',
        'paymentStatus': 'not_applicable',
        'amount': 0,
        'message': 'private cover note',
        'tid': '123456789',
        'payerNumber': '03001234567',
      },
    ];

    test('never exports message/TID/payer number', () {
      for (final anonymized in [false, true]) {
        final csv = buildDataset(
          'applications',
          applications,
          anonymized: anonymized,
        ).render('csv');
        expect(csv, isNot(contains('private cover note')));
        expect(csv, isNot(contains('123456789')));
        expect(csv, isNot(contains('03001234567')));
        expect(csv, contains('Summer Internship'));
      }
    });

    test('anonymized ids join with anonymized users', () {
      final appRows = applicationExportRows(applications, anonymized: true);
      final userRows = userExportRows(users, anonymized: true);
      expect(appRows.first['applicantId'], userRows.first['uid']);
      expect(appRows.first['ownerId'], userRows.last['uid']);
    });

    test('opportunity rows carry poster/status/deadline', () {
      final rows = opportunityExportRows(
        [
          {
            '_id': 'o1',
            'type': 'internship',
            'title': 'Summer Internship',
            'organization': 'Acme',
            'ownerId': 'u2',
            'ownerName': 'Bilal Ahmed',
            'status': 'approved',
            'deadline': '2027-01-31T00:00:00.000Z',
            'applicationsCount': 3,
          },
        ],
        anonymized: false,
      );
      expect(rows.first['ownerName'], 'Bilal Ahmed');
      expect(rows.first['status'], 'approved');
      expect(rows.first['deadline'], contains('2027-01-31'));
      expect(rows.first['applicationsCount'], '3');
    });
  });

  group('filterUsers', () {
    test('searches name/email/phone/institute/roll', () {
      expect(filterUsers(users, query: 'ayesha'), hasLength(1));
      expect(filterUsers(users, query: '0300123'), hasLength(1));
      expect(filterUsers(users, query: 'comsats'), hasLength(1));
      expect(filterUsers(users, query: 'sp23-bcs'), hasLength(1));
      expect(filterUsers(users, query: 'nobody'), isEmpty);
      expect(filterUsers(users), hasLength(2));
    });

    test('role and status filters combine', () {
      expect(filterUsers(users, role: 'client'), hasLength(1));
      expect(filterUsers(users, status: 'verified'), hasLength(1));
      expect(filterUsers(users, status: 'pending'), hasLength(1));
      expect(
        filterUsers(users, role: 'student', status: 'pending'),
        isEmpty,
      );
    });
  });

  group('countBy', () {
    test('counts values, missing under (none)', () {
      expect(countBy(users, 'role'), {'student': 1, 'client': 1});
      expect(countBy(users, 'companyStatus'), {
        'not_required': 1,
        'pending': 1,
      });
      expect(countBy(users, 'missingField'), {'(none)': 2});
    });
  });
}
