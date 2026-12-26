import 'user_repository.dart';

/// Live view over the real users/{uid} profile documents.
///
/// The store's member list does not carry role / discoverable / about /
/// headline / university / location / verificationNote, so discovery,
/// talent, endorsement and admin screens merge these documents (by
/// uid) before filtering or displaying. Every call is best-effort:
/// when Firebase is unavailable (tests, offline first frame) callers
/// get an empty result and fall back to what the store already has —
/// they never invent profile data.
class MemberDirectory {
  MemberDirectory._();

  static final _users = UserRepository();

  /// uid -> profile document, streamed live.
  static Stream<Map<String, Map<String, dynamic>>> watchProfiles() {
    try {
      return _users.watchUsers().map(
        (docs) => {for (final d in docs) '${d['_id']}': d},
      );
    } catch (_) {
      return const Stream.empty();
    }
  }

  static Future<Map<String, dynamic>?> fetchProfile(String? uid) async {
    if (uid == null || uid.isEmpty) return null;
    try {
      return await _users.fetchProfile(uid);
    } catch (_) {
      return null;
    }
  }

  /// Writes fields to the signed-in user's own profile document.
  /// Returns false instead of throwing when the write cannot happen.
  static Future<bool> updateOwnProfile(
    String? uid,
    Map<String, dynamic> fields,
  ) async {
    if (uid == null || uid.isEmpty) return false;
    try {
      await _users.updateProfile(uid, fields);
      return true;
    } catch (_) {
      return false;
    }
  }
}

/// True when [doc] (a users/{uid} document, when loaded) says this
/// person may appear in student discovery / talent search: students
/// only, and only while their profile is discoverable. A missing
/// document means "not loaded yet", not "hidden".
bool isDiscoverableStudent(Map<String, dynamic>? doc) {
  if (doc == null) return true;
  final role = doc['role'] as String?;
  if (role != null && role.isNotEmpty && role != 'student') return false;
  if (doc['discoverable'] == false) return false;
  // Pending/rejected student-card accounts stay out of discovery
  // until an admin approves them.
  if (doc['verificationMethod'] == 'student_card' &&
      doc['verificationStatus'] != 'verified') {
    return false;
  }
  return true;
}

/// True when [doc] belongs to a teacher/admin who may endorse skills.
bool isEndorserProfile(Map<String, dynamic>? doc) {
  if (doc == null) return false;
  final role = doc['role'] as String?;
  return role == 'teacher' || role == 'admin';
}
