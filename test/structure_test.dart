import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/core/structure.dart';
import 'package:talaash_app/data/store.dart';

void main() {
  group('CGPA (optional, 0-4)', () {
    test('blank is allowed and parses to null', () {
      expect(Cgpa.validate(''), isNull);
      expect(Cgpa.validate(null), isNull);
      expect(Cgpa.parse(''), isNull);
    });
    test('valid values parse', () {
      expect(Cgpa.parse('3.75'), 3.75);
      expect(Cgpa.parse('4'), 4.0);
      expect(Cgpa.parse('0'), 0.0);
      expect(Cgpa.format(3.5), '3.50');
    });
    test('out of range / junk rejected', () {
      expect(Cgpa.validate('4.01'), isNotNull);
      expect(Cgpa.validate('-1'), isNotNull);
      expect(Cgpa.validate('abc'), isNotNull);
      expect(Cgpa.validate('3.755'), isNotNull);
      expect(Cgpa.parse('9'), isNull);
    });
  });

  group('Skills limits', () {
    test('max 15, each <= 40 chars, no duplicates', () {
      expect(Skills.validate('Flutter, AI'), isNull);
      expect(Skills.validate(List.filled(16, 'x').join(',')), isNotNull);
      expect(Skills.validate('a' * 41), isNotNull);
      expect(Skills.validate('Flutter, flutter'), isNotNull);
    });
  });

  group('Profile = CV', () {
    test('only real fields appear', () {
      final cv = cvSummary(
        name: 'Ali',
        university: 'COMSATS',
        degree: 'BS CS',
        semester: 6,
        cgpa: 3.5,
        skills: 'Flutter, Firebase',
        projects: [(title: 'Talaash', detail: 'Flutter', year: '2026')],
        internships: [(title: 'Intern', detail: 'Micro X', year: '2026')],
        affiliation: 'Flutter Intern at Micro X',
      );
      expect(cv, contains('BS CS · COMSATS · Semester 6 · CGPA 3.50'));
      expect(cv, contains('Skills: Flutter, Firebase'));
      expect(cv, contains('Projects: Talaash · Flutter · 2026'));
      expect(cv, contains('Internships: Intern · Micro X · 2026'));
      final empty = cvSummary(name: 'Ali');
      expect(empty, isNot(contains('CGPA')));
      expect(empty, isNot(contains('Skills:')));
    });
    test('snapshot is structured and bounded', () {
      final snap = cvSnapshot(name: 'Ali', cgpa: 3.5, skills: 'Flutter');
      expect(snap['cgpa'], 3.5);
      expect(snap['skills'], ['Flutter']);
      expect(snap.containsKey('university'), isFalse);
    });
  });

  group('Duplicate apply guard', () {
    final apps = [
      (
        targetType: 'project',
        targetId: 'p1',
        applicantId: 'me',
        status: 'Pending',
      ),
      (
        targetType: 'project',
        targetId: 'p2',
        applicantId: 'me',
        status: 'Rejected',
      ),
    ];
    test('active application blocks, rejected does not', () {
      expect(
        alreadyApplied(
          applications: apps,
          targetType: 'project',
          targetId: 'p1',
          myUid: 'me',
        ),
        isTrue,
      );
      expect(
        alreadyApplied(
          applications: apps,
          targetType: 'project',
          targetId: 'p2',
          myUid: 'me',
        ),
        isFalse,
      );
      expect(
        alreadyApplied(
          applications: apps,
          targetType: 'gig',
          targetId: 'p1',
          myUid: 'me',
        ),
        isFalse,
      );
    });
  });

  group('Skill-matched gig ranking', () {
    test('more matched skills rank first with reason', () {
      final gigs = [
        TGig(1, 'Logo design', 'Design', 5000, 'Figma logo', 'A'),
        TGig(
          2,
          'Flutter app',
          'Development',
          20000,
          'Flutter Firebase app',
          'B',
        ),
        TGig(3, 'Flutter UI', 'Development', 9000, 'Flutter screens', 'C'),
      ];
      final ranked = rankBySkills<TGig>(
        gigs,
        mySkills: 'Flutter, Firebase',
        textOf: (g) => '${g.title} ${g.category} ${g.description}',
      );
      expect(ranked.first.item.id, 2);
      expect(ranked.first.score, 100);
      expect(ranked.first.reason, contains('Flutter'));
      expect(ranked.last.item.id, 1);
      expect(ranked.last.reason, isEmpty);
    });
    test('whole-skill matching: AI does not match "available"', () {
      final ranked = rankBySkills<String>(
        ['available now', 'AI chatbot'],
        mySkills: 'AI',
        textOf: (t) => t,
      );
      expect(ranked.first.item, 'AI chatbot');
      expect(ranked.last.score, 0);
    });
  });

  group('Talent search skill + city', () {
    test('both filters must match', () {
      expect(
        talentMatches(
          skills: 'Flutter, Firebase',
          city: 'Sahiwal',
          skillQuery: 'flutter',
          cityQuery: 'sahiwal',
        ),
        isTrue,
      );
      expect(
        talentMatches(
          skills: 'Flutter',
          city: 'Lahore',
          skillQuery: 'flutter',
          cityQuery: 'sahiwal',
        ),
        isFalse,
      );
      expect(talentMatches(skills: '', city: ''), isTrue);
    });
  });

  group('Company affiliation', () {
    test('role required with company, never self', () {
      expect(
        Affiliation.validate(companyId: '', role: '', myUid: 'me'),
        isNull,
      );
      expect(
        Affiliation.validate(companyId: 'c1', role: '', myUid: 'me'),
        isNotNull,
      );
      expect(
        Affiliation.validate(companyId: 'me', role: 'Intern', myUid: 'me'),
        isNotNull,
      );
      expect(
        Affiliation.validate(
          companyId: 'c1',
          role: 'Flutter Intern',
          myUid: 'me',
        ),
        isNull,
      );
      expect(
        Affiliation.label('Micro X', 'Flutter Intern'),
        'Flutter Intern at Micro X',
      );
    });
  });

  group('Store companies + CV', () {
    test('companies are clients only, sorted by real followers', () {
      final store = TalaashStore();
      store.members.addAll([
        TMember(1, 'Student', 'Flutter', 5, 0, uid: 's1', role: 'student'),
        TMember(
          2,
          'Owner A',
          '',
          1,
          0,
          uid: 'c1',
          role: 'client',
          company: 'Alpha',
          followers: 3,
        ),
        TMember(
          3,
          'Owner B',
          '',
          1,
          0,
          uid: 'c2',
          role: 'client',
          company: 'Beta',
          followers: 9,
        ),
        TMember(
          4,
          'Intern',
          'Flutter',
          6,
          0,
          uid: 's2',
          role: 'student',
          companyId: 'c2',
          companyName: 'Beta',
          companyRole: 'Intern',
        ),
      ]);
      expect(store.companies.map((c) => c.company), ['Beta', 'Alpha']);
      expect(store.companyPeople('c2').single.name, 'Intern');
      store.dispose();
    });

    test('myCvText carries student fields', () {
      final store = TalaashStore();
      store.name = 'Ali';
      store.university = 'COMSATS';
      store.degree = 'BS CS';
      store.semester = 6;
      store.cgpa = 3.5;
      store.skills = 'Flutter';
      expect(store.myCvText(), contains('CGPA 3.50'));
      expect(store.myCvSnapshot()['degree'], 'BS CS');
      store.dispose();
    });
  });
}
