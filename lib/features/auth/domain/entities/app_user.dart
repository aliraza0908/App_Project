/// Domain entity: the signed-in user as the app understands them.
/// Pure Dart — no Firebase types leak into the domain layer.
class AppUser {
  const AppUser({required this.uid, required this.name, required this.email, required this.role, this.emailVerified = false});
  final String uid;
  final String name;
  final String email;
  final String role; // student | client | admin
  final bool emailVerified;
}
