/// Web-parity rules (talaash.microx.tech, 25 Dec 2026): strict email
/// validation, text limits, student-card verification state and the
/// honest template description suggestion. Pure Dart, unit-tested.
class Limits {
  static const name = 60;
  static const email = 254;
  static const password = 72;
  static const institute = 80;
  static const degree = 60;
  static const rollNumber = 30;
  static const city = 80;
  static const company = 80;
  static const businessType = 60;
  static const industry = 60;
  static const bio = 500;
  static const skill = 40;
  static const maxSkills = 15;
  static const title = 120;
  static const description = 3000;
  static const comment = 1000;
  static const message = 2000;
  static const search = 100;
  static const maxPrice = 10000000;
}

const businessTypes = [
  'Startup',
  'Agency',
  'Company',
  'Shop',
  'Individual',
  'Other',
];

const industries = [
  'Technology',
  'Education',
  'Healthcare',
  'Retail',
  'Food',
  'Real Estate',
  'Marketing',
  'Finance',
  'Travel',
  'Other',
];

/// Strict email check matching the web: real TLD allowlist, so
/// gmail.cam / gmail.con / gmail.com.com are rejected, with a typo
/// suggestion for common domains (gmial.com -> gmail.com).
class EmailValidation {
  static const _tlds = {
    'com',
    'pk',
    'org',
    'net',
    'io',
    'co',
    'me',
    'info',
    'biz',
    'edu',
    'gov',
    'ac',
    'uk',
    'us',
    'ae',
    'sa',
    'ca',
    'au',
    'de',
    'fr',
    'app',
    'dev',
    'tech',
    'online',
    'site',
    'store',
    'xyz',
  };
  static const _knownDomains = [
    'gmail.com',
    'yahoo.com',
    'outlook.com',
    'hotmail.com',
    'icloud.com',
    'live.com',
    'proton.me',
  ];

  static String? validate(String? value) {
    final v = (value ?? '').trim().toLowerCase();
    if (v.isEmpty) return 'Email is required';
    if (v.length > Limits.email) return 'Email is too long';
    if (v.contains(' ') || v.split('@').length != 2) {
      return 'Enter a valid email address (e.g. name@example.com)';
    }
    final parts = v.split('@');
    final local = parts[0], domain = parts[1];
    if (local.isEmpty ||
        local.startsWith('.') ||
        local.endsWith('.') ||
        local.contains('..') ||
        !RegExp(r'^[a-z0-9._%+-]+$').hasMatch(local)) {
      return 'Enter a valid email address (e.g. name@example.com)';
    }
    final labels = domain.split('.');
    if (labels.length < 2 ||
        labels.any(
          (l) =>
              l.isEmpty ||
              l.startsWith('-') ||
              l.endsWith('-') ||
              !RegExp(r'^[a-z0-9-]+$').hasMatch(l),
        )) {
      return 'Enter a valid email address (e.g. name@example.com)';
    }
    // gmail.com.com and friends: a known TLD repeated as a label.
    if (labels.length >= 3 &&
        _tlds.contains(labels[labels.length - 2]) &&
        labels[labels.length - 2] == labels.last) {
      return 'That email looks wrong. Check the ending (e.g. .com).';
    }
    final tld = labels.last;
    final second = labels[labels.length - 2];
    final okTld =
        _tlds.contains(tld) ||
        (tld == 'pk' &&
            const {'edu', 'ac', 'gov', 'com', 'org', 'net'}.contains(second)) ||
        (tld == 'uk' && const {'ac', 'co', 'gov', 'org'}.contains(second));
    if (!okTld) {
      final suggestion = _suggest(domain);
      return suggestion != null
          ? 'Did you mean $local@$suggestion?'
          : 'That email ending is not valid. Check it (e.g. .com).';
    }
    final suggestion = _suggest(domain);
    if (suggestion != null && suggestion != domain) {
      return 'Did you mean $local@$suggestion?';
    }
    return null;
  }

  static String? _suggest(String domain) {
    for (final known in _knownDomains) {
      if (domain == known) return null;
      if (_distance(domain, known) <= 2) return known;
    }
    return null;
  }

  static int _distance(String a, String b) {
    final d = List.generate(
      a.length + 1,
      (i) => List.generate(b.length + 1, (j) => i == 0 ? j : (j == 0 ? i : 0)),
    );
    for (var i = 1; i <= a.length; i++) {
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        d[i][j] = [
          d[i - 1][j] + 1,
          d[i][j - 1] + 1,
          d[i - 1][j - 1] + cost,
        ].reduce((x, y) => x < y ? x : y);
      }
    }
    return d[a.length][b.length];
  }
}

/// Student verification: university email (instant) or student card
/// (admin review). Pending/rejected card students can browse but
/// cannot post, comment, like, connect, message or use escrow.
class StudentVerification {
  static const methodEmail = 'university_email';
  static const methodCard = 'student_card';

  static bool isPendingCard(String method, String status) =>
      method == methodCard && status != 'verified';

  static bool canInteract(String role, String method, String status) =>
      role != 'student' || !isPendingCard(method, status);

  static String badgeLabel(String method, bool verified) {
    if (!verified) return '';
    return method == methodCard
        ? 'Student verified by student card'
        : 'Student verified by university email';
  }

  static String? rollNumber(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Roll number is required';
    if (v.length < 3 || v.length > Limits.rollNumber) {
      return 'Roll number must be 3-${Limits.rollNumber} characters';
    }
    if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9\-/]*$').hasMatch(v)) {
      return 'Use letters, numbers and dashes only (e.g. FA24-BSE-105)';
    }
    return null;
  }
}

/// Admin student-card rejection: the admin must SELECT a reason
/// (free text alone is not accepted any more). "Other" additionally
/// requires a note. The composed string is stored as
/// verificationRejectionReason and shown to the student, who can
/// then resubmit from their profile.
class VerificationRejection {
  static const blurryPhoto = 'Blurry photo';
  static const expiredCard = 'Old or expired card';
  static const nameMismatch = 'Name does not match';
  static const rollMismatch = 'Roll number does not match';
  static const other = 'Other';

  static const reasons = [
    blurryPhoto,
    expiredCard,
    nameMismatch,
    rollMismatch,
    other,
  ];

  /// Why [selected]/[note] cannot be submitted yet, or null when the
  /// rejection may go ahead.
  static String? error(String? selected, String note) {
    if (selected == null || !reasons.contains(selected)) {
      return 'Select a rejection reason.';
    }
    if (selected == other && note.trim().isEmpty) {
      return 'Write a short note for "Other".';
    }
    return null;
  }

  /// The student-facing reason text, or null when invalid (see
  /// [error]). A note is appended when the admin wrote one.
  static String? compose(String? selected, String note) {
    if (error(selected, note) != null) return null;
    // Single line: firestore.rules validates the composed reason
    // with a regex whose . does not cross newlines.
    final cleanNote = note.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleanNote.isEmpty) return selected;
    return selected == other ? '$other: $cleanNote' : '$selected — $cleanNote';
  }
}

/// Unique institute + roll number, enforced by a `rollClaims`
/// document whose id is the normalized pair. Normalization must
/// stay identical to firestore.rules (which recomputes the id from
/// the profile's university/rollNumber with replace()): institute
/// lower-cased with every non-alphanumeric run collapsed to one
/// dash, roll lower-cased with separators removed — so
/// "COMSATS  Sahiwal" / "FA24-BSE-105" and "comsats sahiwal" /
/// "fa24bse105" are the same claim.
class RollClaim {
  static const duplicateMessage =
      'This roll number is already registered at this institute. '
      'If this is your roll number, sign in with your existing '
      'account or contact the Talaash admin.';

  static String normalizeInstitute(String value) => value
      .toLowerCase()
      .trim()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');

  static String normalizeRoll(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  /// Claim document id, or null when either side normalizes to
  /// nothing (no claim can be made for a blank institute/roll).
  static String? claimId(String institute, String roll) {
    final inst = normalizeInstitute(institute);
    final r = normalizeRoll(roll);
    if (inst.isEmpty || r.isEmpty) return null;
    return '${inst}__$r';
  }
}

/// Admin verification queue order: oldest request first so nobody
/// waits behind newer sign-ups. Requests without a timestamp
/// (legacy accounts from before verificationRequestedAt existed)
/// sort by account creation, then by key for a stable order.
int verificationQueueOrder(
  DateTime? aRequestedAt,
  DateTime? aCreatedAt,
  String aKey,
  DateTime? bRequestedAt,
  DateTime? bCreatedAt,
  String bKey,
) {
  final a = aRequestedAt ?? aCreatedAt;
  final b = bRequestedAt ?? bCreatedAt;
  if (a == null && b == null) return aKey.compareTo(bKey);
  if (a == null) return 1; // unknown age goes last, never jumps queue
  if (b == null) return -1;
  final byTime = a.compareTo(b);
  return byTime != 0 ? byTime : aKey.compareTo(bKey);
}

/// Honest template suggestion (no AI key in the app). Labelled as a
/// template in the UI; the user edits it before saving.
String templateDescription({
  required String role,
  String name = '',
  String skills = '',
  String company = '',
  String businessType = '',
  String industry = '',
  String city = '',
  String institute = '',
  String degree = '',
}) {
  if (role == 'client') {
    final who = company.trim().isEmpty ? 'We' : company.trim();
    final type = businessType.trim().isEmpty
        ? ''
        : 'a ${businessType.trim().toLowerCase()}';
    final ind = industry.trim().isEmpty ? '' : ' in ${industry.trim()}';
    final where = city.trim().isEmpty ? '' : ', based in ${city.trim()}';
    return '$who${type.isEmpty ? '' : ' is $type'}$ind$where. '
        'We hire verified students for real projects and pay through '
        'Talaash escrow, so work starts with trust on both sides.';
  }
  final skillText = skills.trim().isEmpty
      ? 'practical, project-based skills'
      : skills.trim();
  final study = [
    if (degree.trim().isNotEmpty) degree.trim(),
    if (institute.trim().isNotEmpty) 'at ${institute.trim()}',
  ].join(' ');
  return '${name.trim().isEmpty ? 'I am a student' : 'I am ${name.trim()}, a student'}'
      '${study.isEmpty ? '' : ' studying $study'}. '
      'My strengths are $skillText. I deliver clean, tested work, '
      'communicate clearly, and finish on the agreed timeline.';
}
