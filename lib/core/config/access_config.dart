/// Access rules for Talaash accounts.
///
/// 1. Students must register with a university email (.edu.pk).
///    Clients may use any email.
/// 2. Admin portal access is granted to an allowlist of emails.
///    Ali adds the real emails later in ONE place: the Firestore
///    document `config/admins` with field `emails` (list of strings),
///    editable in Firebase Console without an app update. The list
///    below is only a local fallback placeholder — keep it empty in
///    production and manage admins from Firestore.
class AccessConfig {
  static const studentEmailError =
      'Students must register with their university email (.edu.pk)';

  /// Firestore document holding the admin allowlist:
  /// config/admins -> { emails: ['name@example.com', ...] }
  static const adminConfigCollection = 'config';
  static const adminConfigDocument = 'admins';
  static const adminEmailsField = 'emails';

  /// Placeholder fallback. Ali: add admin emails in Firestore
  /// (config/admins), not here — this list ships inside the app.
  static const List<String> adminEmailAllowlist = [];

  static bool isUniversityEmail(String email) {
    final domain = email.trim().toLowerCase().split('@').last;
    return domain == 'edu.pk' || domain.endsWith('.edu.pk');
  }

  /// Student accounts use a .edu.pk email OR the student-card
  /// route (any valid email + card photo, admin review). Every
  /// other role (client, admin) may use any valid email.
  static bool canRegisterAs(
    String role,
    String email, {
    String verificationMethod = 'university_email',
  }) =>
      role != 'student' ||
      verificationMethod == 'student_card' ||
      isUniversityEmail(email);

  /// Shown when a banned account tries to sign in or re-enter the app.
  static const bannedError =
      'Your Talaash account has been suspended by an administrator. '
      'You cannot use Talaash with this account. If you believe this '
      'is a mistake, please contact the Talaash team.';

  /// True when a users/{uid} profile document says the account is
  /// banned. Canonical field is `banned: true` (set by an admin with
  /// banReason / bannedAt / bannedBy); `accountStatus: 'banned'` is
  /// honoured too so a manual Firebase Console edit also works.
  static bool isBannedProfile(Map<String, dynamic>? profile) =>
      profile != null &&
      (profile['banned'] == true || profile['accountStatus'] == 'banned');

  /// The admin's ban reason from the profile, or '' when none was given.
  static String banReasonOf(Map<String, dynamic>? profile) =>
      (profile?['banReason'] as String?)?.trim() ?? '';

  static bool isAdminEmail(String email, [List<String>? allowlist]) {
    final list = allowlist ?? adminEmailAllowlist;
    final normalized = email.trim().toLowerCase();
    return list.any((e) => e.trim().toLowerCase() == normalized);
  }
}
