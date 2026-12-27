import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/opportunities/domain/opportunity.dart';
import 'package:talaash_app/features/product/domain/product_logic.dart';

Opportunity opp({
  String type = 'internship',
  String status = 'approved',
  DateTime? deadline,
  int fee = 0,
  String eligibilityGender = 'all',
  String eligibilityProvince = '',
  String eligibilityCity = '',
  double? minCgpa,
  List<String> eligibleDegrees = const [],
  int minSemester = 0,
  int maxSemester = 0,
}) => Opportunity(
  id: 'opp1',
  type: type,
  title: 'Summer Internship',
  organization: 'Micro X',
  description: 'A real internship description here.',
  deadline: deadline ?? DateTime(2027, 2, 1, 23, 59),
  ownerId: 'company1',
  status: status,
  fee: fee,
  eligibilityGender: eligibilityGender,
  eligibilityProvince: eligibilityProvince,
  eligibilityCity: eligibilityCity,
  minCgpa: minCgpa,
  eligibleDegrees: eligibleDegrees,
  minSemester: minSemester,
  maxSemester: maxSemester,
);

EligibilityProfile profile({
  String gender = 'female',
  String province = 'Punjab',
  String city = 'Sahiwal',
  double? cgpa = 3.5,
  String degree = 'BS Computer Science',
  int semester = 6,
}) => (
  gender: gender,
  province: province,
  city: city,
  cgpa: cgpa,
  degree: degree,
  semester: semester,
);

void main() {
  final now = DateTime(2027, 1, 20, 12);

  group('deadline + expiry', () {
    test('countdown text', () {
      expect(deadlineCountdown(DateTime(2027, 1, 19), now), 'Expired');
      expect(
        deadlineCountdown(DateTime(2027, 1, 20, 23, 59), now),
        'Closes today',
      );
      expect(
        deadlineCountdown(DateTime(2027, 1, 21, 23, 59), now),
        '1 day left',
      );
      expect(
        deadlineCountdown(DateTime(2027, 2, 1, 23, 59), now),
        '12 days left',
      );
    });

    test('expired and pending are hidden from public list', () {
      final list = publicOpportunities([
        opp(deadline: DateTime(2027, 1, 10)),
        opp(status: 'pending'),
        opp(status: 'rejected'),
        opp(status: 'removed'),
        opp(),
      ], now);
      expect(list.length, 1);
      expect(list.single.isPublicAt(now), isTrue);
    });

    test('public list sorts soonest deadline first', () {
      final list = publicOpportunities([
        opp(deadline: DateTime(2027, 3, 1)),
        opp(deadline: DateTime(2027, 2, 1)),
      ], now);
      expect(list.first.deadline, DateTime(2027, 2, 1));
    });
  });

  group('validation safeguards', () {
    String? validate({
      String type = 'internship',
      DateTime? deadline,
      bool noDeadline = false,
      int fee = 0,
      String sourceUrl = '',
      bool adminVerified = false,
    }) => validateOpportunity(
      type: type,
      title: 'Summer Internship',
      organization: 'Micro X',
      description: 'A real internship description here.',
      deadline: noDeadline ? null : (deadline ?? DateTime(2027, 2, 1)),
      fee: fee,
      sourceUrl: sourceUrl,
      adminVerified: adminVerified,
      now: now,
    );

    test('deadline is required and must be future', () {
      expect(validate(noDeadline: true), contains('deadline is required'));
      expect(validate(deadline: DateTime(2027, 1, 1)), contains('future'));
      expect(validate(), isNull);
    });

    test('fee > 0 rejected for internship and scholarship', () {
      expect(validate(fee: 5000), contains('always free'));
      expect(validate(type: 'scholarship', fee: 1), contains('always free'));
      expect(validate(type: 'job', fee: 0), isNull);
      expect(validate(type: 'gig', fee: 0), isNull);
    });

    test('admin verified needs a source link', () {
      expect(validate(adminVerified: true), contains('source link'));
      expect(
        validate(
          adminVerified: true,
          sourceUrl: 'https://example.edu.pk/scholarship',
        ),
        isNull,
      );
      expect(
        validate(adminVerified: true, sourceUrl: 'http://insecure.example'),
        contains('https'),
      );
    });
  });

  group('eligibility', () {
    test('open opportunity has no summary and no blockers', () {
      expect(eligibilitySummary(opp()), isEmpty);
      expect(eligibilityBlockers(opp(), profile()), isEmpty);
    });

    test('gender gate blocks mismatch and missing profile gender', () {
      final o = opp(eligibilityGender: 'female');
      expect(eligibilitySummary(o), ['Female applicants only']);
      expect(eligibilityBlockers(o, profile()), isEmpty);
      expect(
        eligibilityBlockers(o, profile(gender: 'male')).single,
        contains('female applicants only'),
      );
      expect(
        eligibilityBlockers(o, profile(gender: '')).single,
        contains('Add your gender'),
      );
    });

    test('province and city gates', () {
      final o = opp(eligibilityProvince: 'Sindh', eligibilityCity: 'Karachi');
      final reasons = eligibilityBlockers(o, profile());
      expect(reasons.length, 2);
      expect(reasons.first, contains('Sindh'));
      expect(
        eligibilityBlockers(o, profile(province: 'sindh', city: 'karachi')),
        isEmpty,
      );
      expect(
        eligibilityBlockers(o, profile(province: '', city: '')).first,
        contains('Add your province'),
      );
    });

    test('min CGPA gate, missing CGPA never passes', () {
      final o = opp(minCgpa: 3.0);
      expect(eligibilitySummary(o), ['CGPA 3.00 or above']);
      expect(eligibilityBlockers(o, profile(cgpa: 3.0)), isEmpty);
      expect(
        eligibilityBlockers(o, profile(cgpa: 2.8)).single,
        contains('2.80'),
      );
      expect(
        eligibilityBlockers(o, profile(cgpa: null)).single,
        contains('Add your CGPA'),
      );
    });

    test('degree and semester gates', () {
      final o = opp(
        eligibleDegrees: ['BS Computer Science'],
        minSemester: 5,
        maxSemester: 8,
      );
      expect(eligibilityBlockers(o, profile()), isEmpty);
      expect(
        eligibilityBlockers(o, profile(degree: 'BS Mathematics')).single,
        contains('BS Computer Science'),
      );
      expect(
        eligibilityBlockers(o, profile(semester: 3)).single,
        contains('semester 5 or above'),
      );
      expect(
        eligibilityBlockers(o, profile(semester: 10)).single,
        contains('up to semester 8'),
      );
    });
  });

  group('opportunity applications have no escrow', () {
    test('Accepted -> Completed without payment', () {
      expect(
        canTransitionApplicationStatus(
          'Accepted',
          'Completed',
          paymentStatus: 'not_applicable',
        ),
        isTrue,
      );
      expect(
        canTransitionApplicationStatus(
          'Accepted',
          'Rejected',
          paymentStatus: 'not_applicable',
        ),
        isTrue,
      );
      // Gig/project escrow gate unchanged.
      expect(
        canTransitionApplicationStatus(
          'Accepted',
          'Completed',
          paymentStatus: 'pending',
        ),
        isFalse,
      );
    });
  });
  group('professional retention', () {
    test('personalized ranking puts field/semester/university first', () {
      final mine = opp(
        eligibleDegrees: ['BS Computer Science'],
        minSemester: 5,
        maxSemester: 8,
      );
      final other = Opportunity(
        id: 'opp2',
        type: 'internship',
        title: 'Marketing Internship',
        organization: 'Other Co',
        description: 'Marketing work.',
        deadline: DateTime(2027, 1, 25),
        ownerId: 'company2',
        status: 'approved',
      );
      final personal = (
        university: 'COMSATS Sahiwal',
        degree: 'BS Computer Science',
        semester: 6,
        city: 'Sahiwal',
        province: 'Punjab',
        skills: ['Flutter'],
      );
      final ranked = personalizedOpportunities(
        [other, mine],
        now,
        profile(),
        personal,
      );
      expect(ranked.first.id, 'opp1');
      final match = opportunityMatchScore(mine, profile(), personal);
      expect(match.reasons, contains('You are eligible'));
      expect(match.reasons, contains('Open to semester 6'));
    });

    test('tracker includes Viewed step', () {
      expect(applicationNextStatuses('Pending'), contains('Viewed'));
      expect(applicationNextStatuses('Viewed'), contains('Shortlisted'));
      expect(applicationTrackerLabel('Viewed'), 'Viewed by company');
      expect(
        canTransitionApplicationStatus(
          'Pending',
          'Viewed',
          paymentStatus: 'not_applicable',
        ),
        isTrue,
      );
    });

    test('deadline reminder windows and WhatsApp opt-in link', () {
      expect(deadlineReminderWindow(DateTime(2027, 1, 22, 12), now), 2);
      expect(deadlineReminderWindow(DateTime(2027, 1, 21, 12), now), 1);
      expect(deadlineReminderWindow(DateTime(2027, 2, 1), now), 0);
      expect(
        whatsappReminderLink('Internship', DateTime(2027, 2, 1)),
        startsWith('https://wa.me/?text='),
      );
    });
  });
}
