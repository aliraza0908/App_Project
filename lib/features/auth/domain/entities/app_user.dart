/// Domain entity: the signed-in user as the app understands them.
/// Pure Dart — no Firebase types leak into the domain layer.
class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.emailVerified = false,
    this.banned = false,
    this.banReason = '',
  });
  final String uid;
  final String name;
  final String email;
  final String role; // student | client | admin
  final bool emailVerified;

  /// True when an admin has suspended this account
  /// (users/{uid}.banned). Banned users are signed straight back out
  /// at login / app entry, and firestore.rules blocks their writes.
  final bool banned;
  final String banReason;
}
