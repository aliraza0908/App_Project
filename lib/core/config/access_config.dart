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

  /// Student accounts require a .edu.pk email; every other role
  /// (client, admin) may use any valid email.
  static bool canRegisterAs(String role, String email) =>
      role != 'student' || isUniversityEmail(email);

  static bool isAdminEmail(String email, [List<String>? allowlist]) {
    final list = allowlist ?? adminEmailAllowlist;
    final normalized = email.trim().toLowerCase();
    return list.any((e) => e.trim().toLowerCase() == normalized);
  }
}
