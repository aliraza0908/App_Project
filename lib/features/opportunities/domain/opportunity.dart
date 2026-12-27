/// Opportunities (scholarships, internships, jobs, gigs) with
/// fake-protection safeguards. Pure Dart, unit-tested:
///
/// - every opportunity has a REQUIRED deadline; expired ones are
///   auto-hidden from public lists and badged Expired in detail/admin,
/// - eligibility (gender, province/city, min CGPA, degree, semester)
///   is shown before applying and blocks ineligible applications
///   with a plain reason,
/// - a fee is never allowed on an internship or scholarship
///   (fee must be 0 — the classic fake-internship scam),
/// - company posts stay `pending` until an admin approves them;
///   only approved, unexpired opportunities are public.
library;

/// Opportunity types stored on opportunities/{id}.type.
const opportunityTypes = ['scholarship', 'internship', 'job', 'gig'];

String opportunityTypeLabel(String type) => switch (type) {
  'scholarship' => 'Scholarship',
  'internship' => 'Internship',
  'job' => 'Job',
  'gig' => 'Gig',
  _ => type,
};

/// Moderation states. Company posts start `pending`; an admin moves
/// them to `approved` (public), `rejected` or `removed`. Admin-added
/// verified opportunities are created `approved` directly.
const opportunityStatuses = ['pending', 'approved', 'rejected', 'removed'];

/// Eligibility gender values: everyone, or one gender only
/// (e.g. a women-only scholarship).
const eligibilityGenders = ['all', 'female', 'male'];

/// Profile gender values (users/{uid}.gender); '' = not shared.
const profileGenders = ['', 'female', 'male'];

/// Provinces/territories a student can pick on their profile and an
/// opportunity can restrict eligibility to. '' means all of Pakistan.
const pakistanProvinces = [
  'Punjab',
  'Sindh',
  'Khyber Pakhtunkhwa',
  'Balochistan',
  'Gilgit-Baltistan',
  'Azad Jammu and Kashmir',
  'Islamabad Capital Territory',
];

/// The standing warning shown on every opportunity surface.
const neverPayWarning =
    'Never pay for an internship or scholarship. Genuine employers '
    'and scholarship bodies do not charge applicants. If anyone asks '
    'for money, report the opportunity instead of paying.';

/// One opportunity document (opportunities/{id}).
class Opportunity {
  const Opportunity({
    required this.id,
    required this.type,
    required this.title,
    required this.organization,
    required this.description,
    required this.deadline,
    required this.ownerId,
    this.ownerName = '',
    this.status = 'pending',
    this.city = '',
    this.province = '',
    this.fee = 0,
    this.externalUrl = '',
    this.sourceUrl = '',
    this.eligibilityGender = 'all',
    this.eligibilityProvince = '',
    this.eligibilityCity = '',
    this.minCgpa,
    this.eligibleDegrees = const [],
    this.minSemester = 0,
    this.maxSemester = 0,
    this.applicationsCount = 0,
    this.postedByAdmin = false,
    this.verifiedBy = '',
    this.verifiedAt,
    this.rejectionReason = '',
    this.createdAt,
  });

  final String id;
  final String type; // scholarship | internship | job | gig
  final String title;
  final String organization;
  final String description;

  /// Required. Applications close at this moment.
  final DateTime deadline;
  final String ownerId;
  final String ownerName;
  final String status; // pending | approved | rejected | removed

  /// Where the opportunity is based (display only).
  final String city;
  final String province;

  /// Any fee the poster claims applicants must pay. Must be 0 for
  /// internships and scholarships (enforced in validation + rules).
  final int fee;

  /// Optional official apply link — secondary to applying in-app.
  final String externalUrl;

  /// Source link the listing was verified from (required for
  /// admin-added verified opportunities).
  final String sourceUrl;

  // Eligibility ('' / 0 / null / empty list = no restriction).
  final String eligibilityGender; // all | female | male
  final String eligibilityProvince;
  final String eligibilityCity;
  final double? minCgpa;
  final List<String> eligibleDegrees;
  final int minSemester; // 0 = any
  final int maxSemester; // 0 = any

  final int applicationsCount;

  /// True when an admin added this from a real source themselves.
  final bool postedByAdmin;
  final String verifiedBy;
  final DateTime? verifiedAt;
  final String rejectionReason;
  final DateTime? createdAt;

  bool get isVerified => verifiedBy.isNotEmpty;
  bool isExpiredAt(DateTime now) => !deadline.isAfter(now);

  /// Public lists show only approved + unexpired opportunities.
  bool isPublicAt(DateTime now) => status == 'approved' && !isExpiredAt(now);

  String get locationLabel =>
      [city, province].where((x) => x.trim().isNotEmpty).join(', ');

  factory Opportunity.fromMap(String id, Map<String, dynamic> d) {
    DateTime? date(Object? v) => switch (v) {
      DateTime dt => dt,
      _ => null,
    };
    return Opportunity(
      id: id,
      type: '${d['type'] ?? 'job'}',
      title: '${d['title'] ?? ''}',
      organization: '${d['organization'] ?? ''}',
      description: '${d['description'] ?? ''}',
      // Deadline is required by validation + rules; a legacy doc
      // without one reads as long expired, never as open forever.
      deadline: date(d['deadline']) ?? DateTime(2000),
      ownerId: '${d['ownerId'] ?? ''}',
      ownerName: '${d['ownerName'] ?? ''}',
      status: '${d['status'] ?? 'pending'}',
      city: '${d['city'] ?? ''}',
      province: '${d['province'] ?? ''}',
      fee: (d['fee'] as num?)?.toInt() ?? 0,
      externalUrl: '${d['externalUrl'] ?? ''}',
      sourceUrl: '${d['sourceUrl'] ?? ''}',
      eligibilityGender: '${d['eligibilityGender'] ?? 'all'}',
      eligibilityProvince: '${d['eligibilityProvince'] ?? ''}',
      eligibilityCity: '${d['eligibilityCity'] ?? ''}',
      minCgpa: (d['minCgpa'] as num?)?.toDouble(),
      eligibleDegrees: [
        for (final x in (d['eligibleDegrees'] as List? ?? const [])) '$x',
      ],
      minSemester: (d['minSemester'] as num?)?.toInt() ?? 0,
      maxSemester: (d['maxSemester'] as num?)?.toInt() ?? 0,
      applicationsCount: (d['applicationsCount'] as num?)?.toInt() ?? 0,
      postedByAdmin: d['postedByAdmin'] == true,
      verifiedBy: '${d['verifiedBy'] ?? ''}',
      verifiedAt: date(d['verifiedAt']),
      rejectionReason: '${d['rejectionReason'] ?? ''}',
      createdAt: date(d['createdAt']),
    );
  }
}

/// Human countdown to the deadline: "Expired", "Closes today",
/// "1 day left", "12 days left". Whole days are calendar days in
/// local time so "closes tomorrow" never reads as "0 days".
String deadlineCountdown(DateTime deadline, DateTime now) {
  if (!deadline.isAfter(now)) return 'Expired';
  final today = DateTime(now.year, now.month, now.day);
  final lastDay = DateTime(deadline.year, deadline.month, deadline.day);
  final days = lastDay.difference(today).inDays;
  if (days <= 0) {
    final hours = deadline.difference(now).inHours;
    return hours <= 1 ? 'Closes within an hour' : 'Closes today';
  }
  if (days == 1) return '1 day left';
  return '$days days left';
}

String formatDeadline(DateTime deadline) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${deadline.day} ${months[deadline.month - 1]} ${deadline.year}';
}

/// The profile fields eligibility is judged on (users/{uid}).
typedef EligibilityProfile = ({
  String gender,
  String province,
  String city,
  double? cgpa,
  String degree,
  int semester,
});

bool _samePlace(String a, String b) =>
    a.trim().toLowerCase() == b.trim().toLowerCase();

/// Plain-language eligibility lines shown BEFORE applying, e.g.
/// "Female applicants only", "Punjab only", "CGPA 3.00 or above".
/// Empty when the opportunity is open to everyone.
List<String> eligibilitySummary(Opportunity o) => [
  if (o.eligibilityGender == 'female') 'Female applicants only',
  if (o.eligibilityGender == 'male') 'Male applicants only',
  if (o.eligibilityProvince.isNotEmpty)
    '${o.eligibilityProvince} residents only',
  if (o.eligibilityCity.isNotEmpty) '${o.eligibilityCity} residents only',
  if (o.minCgpa != null) 'CGPA ${o.minCgpa!.toStringAsFixed(2)} or above',
  if (o.eligibleDegrees.isNotEmpty) 'Degrees: ${o.eligibleDegrees.join(', ')}',
  if (o.minSemester > 0 && o.maxSemester > 0)
    'Semester ${o.minSemester}–${o.maxSemester}',
  if (o.minSemester > 0 && o.maxSemester == 0)
    'Semester ${o.minSemester} or above',
  if (o.minSemester == 0 && o.maxSemester > 0)
    'Up to semester ${o.maxSemester}',
];

/// Why this profile cannot apply — empty list means eligible.
/// Missing profile data blocks with "add it to your profile" rather
/// than guessing: an unknown CGPA never passes a CGPA gate.
List<String> eligibilityBlockers(Opportunity o, EligibilityProfile p) {
  final reasons = <String>[];
  if (o.eligibilityGender != 'all') {
    final wanted = o.eligibilityGender;
    if (p.gender.isEmpty) {
      reasons.add(
        'This opportunity is for $wanted applicants only. '
        'Add your gender to your profile to apply.',
      );
    } else if (p.gender != wanted) {
      reasons.add('This opportunity is for $wanted applicants only.');
    }
  }
  if (o.eligibilityProvince.isNotEmpty &&
      !_samePlace(p.province, o.eligibilityProvince)) {
    reasons.add(
      p.province.isEmpty
          ? 'This opportunity is for ${o.eligibilityProvince} residents '
                'only. Add your province to your profile to apply.'
          : 'This opportunity is for ${o.eligibilityProvince} residents '
                'only. Your profile says ${p.province}.',
    );
  }
  if (o.eligibilityCity.isNotEmpty && !_samePlace(p.city, o.eligibilityCity)) {
    reasons.add(
      p.city.isEmpty
          ? 'This opportunity is for ${o.eligibilityCity} residents '
                'only. Add your city to your profile to apply.'
          : 'This opportunity is for ${o.eligibilityCity} residents '
                'only. Your profile says ${p.city}.',
    );
  }
  if (o.minCgpa != null) {
    if (p.cgpa == null) {
      reasons.add(
        'This opportunity requires CGPA '
        '${o.minCgpa!.toStringAsFixed(2)} or above. '
        'Add your CGPA to your profile to apply.',
      );
    } else if (p.cgpa! < o.minCgpa!) {
      reasons.add(
        'This opportunity requires CGPA '
        '${o.minCgpa!.toStringAsFixed(2)} or above. '
        'Your profile CGPA is ${p.cgpa!.toStringAsFixed(2)}.',
      );
    }
  }
  if (o.eligibleDegrees.isNotEmpty) {
    // Exact match (after trim), same as firestore.rules: the form
    // tells posters to write degrees exactly as students do.
    final mine = p.degree.trim();
    final matches = o.eligibleDegrees.any((d) => d.trim() == mine);
    if (!matches) {
      reasons.add(
        p.degree.trim().isEmpty
            ? 'This opportunity is for ${o.eligibleDegrees.join(', ')} '
                  'students. Add your degree to your profile to apply.'
            : 'This opportunity is for ${o.eligibleDegrees.join(', ')} '
                  'students. Your profile degree is ${p.degree}.',
      );
    }
  }
  if (o.minSemester > 0 && p.semester < o.minSemester) {
    reasons.add(
      'This opportunity is for semester ${o.minSemester} or above. '
      'Your profile says semester ${p.semester}.',
    );
  }
  if (o.maxSemester > 0 && p.semester > o.maxSemester) {
    reasons.add(
      'This opportunity is for up to semester ${o.maxSemester}. '
      'Your profile says semester ${p.semester}.',
    );
  }
  return reasons;
}

/// Validates a new opportunity before it is written. Returns a
/// user-facing error, or null when valid. [now] is injectable for
/// tests. The same rules are enforced again in firestore.rules.
String? validateOpportunity({
  required String type,
  required String title,
  required String organization,
  required String description,
  required DateTime? deadline,
  required int fee,
  String externalUrl = '',
  String sourceUrl = '',
  bool adminVerified = false,
  String eligibilityGender = 'all',
  String eligibilityProvince = '',
  double? minCgpa,
  int minSemester = 0,
  int maxSemester = 0,
  DateTime? now,
}) {
  final at = now ?? DateTime.now();
  if (!opportunityTypes.contains(type)) return 'Choose an opportunity type';
  if (title.trim().length < 5 || title.trim().length > 120) {
    return 'Title must be 5–120 characters';
  }
  if (organization.trim().length < 2 || organization.trim().length > 120) {
    return 'Organization name must be 2–120 characters';
  }
  if (description.trim().length < 20 || description.trim().length > 3000) {
    return 'Description must be 20–3000 characters';
  }
  if (deadline == null) return 'A deadline is required';
  if (!deadline.isAfter(at)) return 'Deadline must be in the future';
  if (fee < 0) return 'Fee cannot be negative';
  if ((type == 'internship' || type == 'scholarship') && fee > 0) {
    return 'Internships and scholarships on Talaash are always free '
        'to apply for. Remove the fee — charging applicants is not '
        'allowed.';
  }
  bool badUrl(String url) =>
      url.trim().isNotEmpty &&
      !(url.trim().startsWith('https://') && url.trim().length <= 1000);
  if (badUrl(externalUrl)) {
    return 'External link must be a valid https:// link';
  }
  if (badUrl(sourceUrl)) return 'Source link must be a valid https:// link';
  if (adminVerified && sourceUrl.trim().isEmpty) {
    return 'A verified opportunity needs its source link';
  }
  if (!eligibilityGenders.contains(eligibilityGender)) {
    return 'Choose who can apply';
  }
  if (eligibilityProvince.isNotEmpty &&
      !pakistanProvinces.contains(eligibilityProvince)) {
    return 'Choose a province';
  }
  if (minCgpa != null && (minCgpa < 0 || minCgpa > 4)) {
    return 'Minimum CGPA must be between 0 and 4';
  }
  if (minSemester < 0 ||
      minSemester > 12 ||
      maxSemester < 0 ||
      maxSemester > 12) {
    return 'Semester must be between 1 and 12';
  }
  if (minSemester > 0 && maxSemester > 0 && minSemester > maxSemester) {
    return 'Minimum semester cannot be above maximum semester';
  }
  return null;
}

/// Public list order: soonest deadline first (expired and
/// unapproved are filtered out by [Opportunity.isPublicAt]).
List<Opportunity> publicOpportunities(Iterable<Opportunity> all, DateTime now) {
  final list = all.where((o) => o.isPublicAt(now)).toList()
    ..sort((a, b) => a.deadline.compareTo(b.deadline));
  return list;
}

/// Professional retention (25 Dec 2026): personalized ranking so a
/// student sees their own field / semester / university first, an
/// application tracker with a real "Viewed" step, and deadline
/// reminder windows. Pure logic, mirrored by web lib/personalize.ts.
typedef PersonalProfile = ({
  String university,
  String degree,
  int semester,
  String city,
  String province,
  List<String> skills,
});

const _fieldStop = {
  'university',
  'institute',
  'college',
  'of',
  'the',
  'and',
  'pakistan',
  'campus',
  'bs',
  'bachelor',
  'science',
  'degree',
  'students',
  'student',
};

List<String> fieldWords(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
    .split(RegExp(r'\s+'))
    .where((w) => w.length >= 3 && !_fieldStop.contains(w))
    .toSet()
    .toList();

/// Score + honest reasons. Only orders real opportunities.
({int score, List<String> reasons}) opportunityMatchScore(
  Opportunity o,
  EligibilityProfile eligibility,
  PersonalProfile personal,
) {
  final text = '${o.title} ${o.description} ${o.organization}'.toLowerCase();
  final reasons = <String>[];
  var score = 0;
  if (eligibilityBlockers(o, eligibility).isEmpty) {
    score += 30;
    reasons.add('You are eligible');
  } else {
    score -= 25;
  }
  if (o.eligibleDegrees.any(
    (d) => d.trim().toLowerCase() == personal.degree.trim().toLowerCase(),
  )) {
    score += 25;
    reasons.add('For ${personal.degree} students');
  } else if (fieldWords(personal.degree).any(text.contains)) {
    score += 15;
    reasons.add('Matches your field');
  }
  if ((o.minSemester > 0 || o.maxSemester > 0) &&
      (o.minSemester == 0 || personal.semester >= o.minSemester) &&
      (o.maxSemester == 0 || personal.semester <= o.maxSemester)) {
    score += 15;
    reasons.add('Open to semester ${personal.semester}');
  }
  if (fieldWords(personal.university).any(text.contains)) {
    score += 20;
    reasons.add('From your university');
  }
  final matchedSkills = personal.skills
      .where(
        (s) => s.trim().isNotEmpty && text.contains(s.trim().toLowerCase()),
      )
      .take(3)
      .toList();
  if (matchedSkills.isNotEmpty) {
    score += matchedSkills.length * 8 > 24 ? 24 : matchedSkills.length * 8;
    reasons.add('Matches your skills: ${matchedSkills.join(', ')}');
  }
  if (o.eligibilityCity.isNotEmpty &&
      _samePlace(o.eligibilityCity, personal.city)) {
    score += 10;
    reasons.add('In ${personal.city}');
  } else if (o.eligibilityProvince.isNotEmpty &&
      _samePlace(o.eligibilityProvince, personal.province)) {
    score += 6;
    reasons.add('In ${personal.province}');
  }
  return (score: score, reasons: reasons.take(4).toList());
}

/// Personalized order: best match first, then soonest deadline.
List<Opportunity> personalizedOpportunities(
  Iterable<Opportunity> all,
  DateTime now,
  EligibilityProfile eligibility,
  PersonalProfile personal,
) {
  final list = publicOpportunities(all, now);
  final scores = {
    for (final o in list)
      o.id: opportunityMatchScore(o, eligibility, personal).score,
  };
  list.sort((a, b) {
    final byScore = (scores[b.id] ?? 0).compareTo(scores[a.id] ?? 0);
    return byScore != 0 ? byScore : a.deadline.compareTo(b.deadline);
  });
  return list;
}

/// Tracker steps shown to the student, in order.
const applicationTrackerSteps = [
  'Applied',
  'Viewed',
  'Shortlisted',
  'Accepted',
];

/// Stored status -> tracker label ('Pending' is the applied state).
String applicationTrackerLabel(String status) => switch (status) {
  'Pending' => 'Applied',
  'Viewed' => 'Viewed by company',
  _ => status,
};

/// Next owner actions from a stored status, including the Viewed step.
List<String> applicationNextStatuses(String status) => switch (status) {
  'Pending' => ['Viewed', 'Shortlisted', 'Rejected'],
  'Viewed' => ['Shortlisted', 'Rejected'],
  'Shortlisted' => ['Accepted', 'Rejected'],
  'Accepted' => ['Completed', 'Rejected'],
  _ => const [],
};

/// Reminder window: 2 = closes in 1–2 days, 1 = last day, 0 = none.
int deadlineReminderWindow(DateTime deadline, DateTime now) {
  final ms = deadline.difference(now).inMilliseconds;
  if (ms <= 0) return 0;
  if (ms <= 24 * 3600 * 1000) return 1;
  if (ms <= 48 * 3600 * 1000) return 2;
  return 0;
}

/// Opt-in WhatsApp self-reminder link. Talaash never sends bulk WhatsApp.
String whatsappReminderLink(String title, DateTime deadline) {
  final text =
      'Reminder: "$title" on Talaash closes on '
      '${formatDeadline(deadline)}. Apply here: '
      'https://talaash.microx.tech/opportunities';
  return 'https://wa.me/?text=${Uri.encodeComponent(text)}';
}
