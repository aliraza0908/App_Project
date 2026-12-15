import 'app_user.dart';

/// Result of a Google/Apple sign-in. Existing Talaash users come back
/// with [user] set; first-time social users have [needsRole] true and
/// must pick Student or Client before their profile document is created
/// (admin is never self-selected).
class SocialSignInResult {
  const SocialSignInResult({
    required this.uid,
    required this.name,
    required this.email,
    required this.provider,
    this.user,
  });

  final String uid;
  final String name;
  final String email;
  final String provider; // google | apple
  final AppUser? user;

  bool get needsRole => user == null;
}
