/// Admin management rules (pure logic, unit-tested).
///
/// config/admins holds: emails (all admins), superEmails, and
/// permissions {email: [..]}. Ali's email in superEmails makes him
/// super admin. Only super admins manage admins; the last super
/// admin can never be removed or demoted.
class AdminManagement {
  static const permissions = [
    'verification',
    'moderation',
    'escrow',
    'opportunities',
    'referrals',
    'data_center',
    'data_export',
  ];
  static const defaultPermissions = [
    'verification',
    'moderation',
    'escrow',
    'opportunities',
    'referrals',
  ];
  static const labels = {
    'verification': 'Student & company verification',
    'moderation': 'Content moderation',
    'escrow': 'Escrow payments',
    'opportunities': 'Opportunities',
    'referrals': 'Referrals',
    'data_center': 'Data center',
    'data_export': 'Data export',
  };

  static String norm(String email) => email.trim().toLowerCase();

  static bool isSuper(String email, List<String> superEmails) =>
      superEmails.map(norm).contains(norm(email));

  static bool hasPermission(
    String email,
    List<String> superEmails,
    Map<String, List<String>> perms,
    String permission,
  ) {
    if (isSuper(email, superEmails)) return true;
    final mine = perms[norm(email)];
    return (mine == null || mine.isEmpty ? defaultPermissions : mine).contains(
      permission,
    );
  }

  /// Null when allowed, otherwise the reason it is blocked.
  static String? removalBlocker({
    required String actorEmail,
    required String targetEmail,
    required List<String> superEmails,
  }) {
    if (!isSuper(actorEmail, superEmails)) {
      return 'Only a super admin can manage admins.';
    }
    if (isSuper(targetEmail, superEmails) &&
        superEmails.map(norm).toSet().length <= 1) {
      return 'You cannot remove the last super admin.';
    }
    return null;
  }

  static List<String> cleanPermissions(Iterable<String> input) =>
      permissions.where(input.contains).toList();
}
