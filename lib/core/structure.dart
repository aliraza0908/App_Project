/// Student + Company structure (web parity, Dec 2026).
///
/// Talaash has exactly two account types: Student and Company
/// (stored role `client` — the company page IS the client account).
/// There is no professor/professional role. Pure Dart, unit-tested:
/// CGPA validation, skills limits, profile-as-CV text, one-click
/// apply duplicate guard, skill-matched gig ranking with reasons,
/// talent search (skill + city) and company affiliation rules.
import 'parity.dart';

/// CGPA is optional; when given it must be a number in [0, 4].
class Cgpa {
  static String? validate(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return null; // optional
    final n = double.tryParse(v);
    if (n == null) return 'CGPA must be a number between 0 and 4';
    if (n < 0 || n > 4) return 'CGPA must be between 0 and 4';
    // At most two decimals (3.75), never 3.7555.
    if ((n * 100).roundToDouble() != n * 100) {
      return 'CGPA can have at most two decimals (e.g. 3.75)';
    }
    return null;
  }

  /// Parsed CGPA or null when blank/invalid. Never invents a value.
  static double? parse(String? value) {
    if (validate(value) != null) return null;
    final v = (value ?? '').trim();
    return v.isEmpty ? null : double.parse(v);
  }

  static String format(double? cgpa) =>
      cgpa == null ? '' : cgpa.toStringAsFixed(2);
}

/// Skills are one comma-separated string on users/{uid}. At most
/// [Limits.maxSkills] skills, each at most [Limits.skill] chars.
class Skills {
  static List<String> list(String raw) =>
      raw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  static String? validate(String? value) {
    final items = list(value ?? '');
    if (items.length > Limits.maxSkills) {
      return 'Add at most ${Limits.maxSkills} skills';
    }
    for (final item in items) {
      if (item.length > Limits.skill) {
        return 'Each skill must be at most ${Limits.skill} characters';
      }
    }
    final seen = <String>{};
    for (final item in items) {
      if (!seen.add(item.toLowerCase())) return 'Remove duplicate skills';
    }
    return null;
  }
}

/// One CV/profile section entry line: "Title | Detail | Year".
typedef CvEntry = ({String title, String detail, String year});

String _entryLine(CvEntry e) =>
    [e.title, e.detail, e.year].where((x) => x.trim().isNotEmpty).join(' · ');

/// Profile = CV. The exact text sent with a one-click application
/// and shown to the owner in the applicants list. Only real filled
/// fields appear — nothing is invented for empty sections.
String cvSummary({
  required String name,
  String university = '',
  String degree = '',
  int? semester,
  double? cgpa,
  String skills = '',
  List<CvEntry> projects = const [],
  List<CvEntry> internships = const [],
  String affiliation = '',
  String note = '',
}) {
  final study = <String>[
    if (degree.trim().isNotEmpty) degree.trim(),
    if (university.trim().isNotEmpty) university.trim(),
    if (semester != null && semester > 0) 'Semester $semester',
    if (cgpa != null) 'CGPA ${Cgpa.format(cgpa)}',
  ].join(' · ');
  final lines = <String>[
    if (note.trim().isNotEmpty) note.trim(),
    'Profile CV — ${name.trim()}',
    if (study.isNotEmpty) study,
    if (affiliation.trim().isNotEmpty) affiliation.trim(),
    if (Skills.list(skills).isNotEmpty)
      'Skills: ${Skills.list(skills).join(', ')}',
    if (projects.isNotEmpty)
      'Projects: ${projects.take(5).map(_entryLine).join('; ')}',
    if (internships.isNotEmpty)
      'Internships: ${internships.take(5).map(_entryLine).join('; ')}',
  ];
  final text = lines.join('\n');
  // Application message limit in firestore.rules is 2000 chars.
  return text.length <= 2000 ? text : '${text.substring(0, 1997)}...';
}

/// Structured CV snapshot stored on the application document so the
/// owner sees the applicant exactly as they were at apply time.
Map<String, dynamic> cvSnapshot({
  required String name,
  String university = '',
  String degree = '',
  int? semester,
  double? cgpa,
  String skills = '',
  List<CvEntry> projects = const [],
  List<CvEntry> internships = const [],
  String affiliation = '',
}) => {
  'name': name.trim(),
  if (university.trim().isNotEmpty) 'university': university.trim(),
  if (degree.trim().isNotEmpty) 'degree': degree.trim(),
  if (semester != null && semester > 0) 'semester': semester,
  if (cgpa != null) 'cgpa': cgpa,
  if (Skills.list(skills).isNotEmpty) 'skills': Skills.list(skills),
  if (projects.isNotEmpty)
    'projects': [for (final e in projects.take(5)) _entryLine(e)],
  if (internships.isNotEmpty)
    'internships': [for (final e in internships.take(5)) _entryLine(e)],
  if (affiliation.trim().isNotEmpty) 'affiliation': affiliation.trim(),
};

/// Duplicate-application guard: an active (not Rejected/Withdrawn)
/// application by me to the same target blocks a second apply.
bool alreadyApplied({
  required Iterable<
    ({String targetType, String targetId, String? applicantId, String status})
  >
  applications,
  required String targetType,
  required String targetId,
  required String? myUid,
}) {
  if (myUid == null || targetId.isEmpty) return false;
  return applications.any(
    (a) =>
        a.targetType == targetType &&
        a.targetId == targetId &&
        a.applicantId == myUid &&
        a.status != 'Rejected' &&
        a.status != 'Withdrawn',
  );
}

/// One ranked gig/project with the honest reason it ranks there.
class GigMatch<T> {
  const GigMatch(this.item, this.score, this.matchedSkills, this.reason);
  final T item;

  /// 0-100 share of the student's skills found in the listing.
  final int score;
  final List<String> matchedSkills;

  /// e.g. "Matches your skills: Flutter, Firebase" — empty at 0.
  final String reason;
}

/// Skill-matched feed ranking: listings matching more of the
/// student's profile skills rank first; ties keep the incoming
/// (newest-first) order. Whole-skill matching: "AI" does not match
/// inside "available", "Flutter" matches "Flutter app".
List<GigMatch<T>> rankBySkills<T>(
  List<T> items, {
  required String mySkills,
  required String Function(T item) textOf,
}) {
  final skills = Skills.list(mySkills);
  final indexed = <(int, GigMatch<T>)>[];
  for (var i = 0; i < items.length; i++) {
    final text = ' ${textOf(items[i]).toLowerCase()} ';
    final matched = <String>[
      for (final skill in skills)
        if (RegExp(
          r'(^|[^a-z0-9+#])' +
              RegExp.escape(skill.toLowerCase()) +
              r'([^a-z0-9+#]|$)',
        ).hasMatch(text))
          skill,
    ];
    final score = skills.isEmpty
        ? 0
        : (matched.length / skills.length * 100).round().clamp(0, 100);
    indexed.add((
      i,
      GigMatch(
        items[i],
        score,
        matched,
        matched.isEmpty ? '' : 'Matches your skills: ${matched.join(', ')}',
      ),
    ));
  }
  indexed.sort((a, b) {
    final byScore = b.$2.score.compareTo(a.$2.score);
    return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
}

/// Talent search: students filtered by a skill word and/or a city.
/// Both filters are plain substring matches on real profile fields;
/// an empty filter matches everyone.
bool talentMatches({
  required String skills,
  required String city,
  String skillQuery = '',
  String cityQuery = '',
}) {
  final skill = skillQuery.trim().toLowerCase();
  final place = cityQuery.trim().toLowerCase();
  if (skill.isNotEmpty && !skills.toLowerCase().contains(skill)) {
    return false;
  }
  if (place.isNotEmpty && !city.toLowerCase().contains(place)) return false;
  return true;
}

/// Company affiliation: a user links themselves to one company page
/// (a client account) with their role there. Self-declared, shown
/// on their profile and in the company's people list.
class Affiliation {
  static const maxRole = 60;

  static String? validate({
    required String companyId,
    required String role,
    required String? myUid,
  }) {
    if (companyId.isEmpty) {
      return role.trim().isEmpty ? null : 'Choose a company first';
    }
    if (companyId == myUid) return 'You cannot affiliate with yourself';
    if (role.trim().isEmpty) return 'Add your role at this company';
    if (role.trim().length > maxRole) {
      return 'Role must be at most $maxRole characters';
    }
    return null;
  }

  /// "Flutter Intern at Micro X" — empty when not affiliated.
  static String label(String companyName, String role) {
    if (companyName.trim().isEmpty) return '';
    return role.trim().isEmpty
        ? companyName.trim()
        : '${role.trim()} at ${companyName.trim()}';
  }
}

/// Display name of a company page: company name first, account
/// holder name as the honest fallback.
String companyDisplayName(String company, String accountName) =>
    company.trim().isNotEmpty ? company.trim() : accountName.trim();
