import 'package:cloud_firestore/cloud_firestore.dart';
import '../features/retention/domain/retention_logic.dart';
import 'firestore_base.dart';

/// Retention data on EXISTING rules-allowed paths only (no new
/// collections, so no firestore.rules change is needed):
/// - users/{me}/private/retention — digest preference, self-marked
///   prompt days, checklist dismissal (owner-only subcollection).
/// - users/{me}.leaderboardOptIn — owner-written flag other signed-in
///   users can read to build the opt-in leaderboard.
/// - users/{target}/notifications/{deterministicId} — profile-view
///   records (1/viewer/day; a second write the same day is an update
///   only the owner may make, so rules reject it) and endorsement
///   offers. The recipient reads them as "who viewed" / offers.
/// - endorsements/{id} — accepting an offer creates the standard
///   pending endorsement request; the endorser still approves it in
///   the existing Endorsements flow. Nobody can self-endorse.
class RetentionRepository extends FirestoreRepository {
  DocumentReference<Map<String, dynamic>> _privateDoc(String uid) =>
      db.collection('users').doc(uid).collection('private').doc('retention');

  CollectionReference<Map<String, dynamic>> _notifications(String uid) =>
      db.collection('users').doc(uid).collection('notifications');

  // ---------------- private retention state ----------------

  Future<
    ({DigestPreference digest, Set<String> promptDays, bool checklistDismissed})
  >
  loadOwnState(String uid) async {
    final snap = await _privateDoc(uid).get();
    final data = snap.data() ?? const {};
    return (
      digest: DigestPreference.fromKey(data['digestPreference'] as String?),
      promptDays: {
        for (final d in (data['promptDays'] as List? ?? const []))
          if (d is String) d,
      },
      checklistDismissed: data['checklistDismissed'] as bool? ?? false,
    );
  }

  Future<void> saveDigestPreference(String uid, DigestPreference pref) =>
      _privateDoc(uid).set({
        'digestPreference': pref.key,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  /// Records today as a self-marked prompt completion. Returns the
  /// full updated set. Capped to the last 400 days so the doc stays
  /// small; older days simply stop counting toward streaks.
  Future<Set<String>> markPromptDone(
    String uid,
    Set<String> current, {
    DateTime? now,
  }) async {
    final updated = {...current, dayKey(now ?? DateTime.now())}.toList()
      ..sort();
    final capped = updated.length > 400
        ? updated.sublist(updated.length - 400)
        : updated;
    await _privateDoc(uid).set({
      'promptDays': capped,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return capped.toSet();
  }

  Future<void> setChecklistDismissed(String uid, bool dismissed) =>
      _privateDoc(uid).set({
        'checklistDismissed': dismissed,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  // ---------------- leaderboard opt-in ----------------

  Future<bool> loadLeaderboardOptIn(String uid) async {
    final snap = await db.collection('users').doc(uid).get();
    return snap.data()?['leaderboardOptIn'] as bool? ?? false;
  }

  Future<void> setLeaderboardOptIn(String uid, bool optedIn) =>
      db.collection('users').doc(uid).update({
        'leaderboardOptIn': optedIn,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// Opted-in members' public counters for the leaderboard. Activity
  /// counts that live on posts are aggregated by the caller from the
  /// real posts stream; nothing here is estimated.
  Future<List<Map<String, dynamic>>> fetchOptedInUsers() async {
    final snap = await db
        .collection('users')
        .where('leaderboardOptIn', isEqualTo: true)
        .limit(100)
        .get();
    return snap.docs.map(withId).toList();
  }

  // ---------------- profile views: who viewed ----------------

  /// Records that I viewed [targetId]'s profile today. Deterministic
  /// doc id = one record per viewer per day; repeat views are
  /// rejected by rules (update is owner-only) and swallowed here.
  /// Returns true only when a new record was created.
  Future<bool> recordWhoViewed({
    required String viewerId,
    required String viewerName,
    String? viewerPhoto,
    required String targetId,
    DateTime? now,
  }) async {
    if (viewerId == targetId) return false;
    final id = 'pv_${viewerId}_${dayKey(now ?? DateTime.now())}';
    try {
      await _notifications(targetId).doc(id).set({
        'title': '$viewerName viewed your profile',
        'route': '/retention',
        'read': false,
        'actorId': viewerId,
        'actorName': viewerName,
        'actorPhoto': viewerPhoto,
        'type': 'profile_view',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } on FirebaseException {
      // Already recorded today, or browse-only account: the counter
      // in ProductRepository still counts the view; who-viewed just
      // has no new entry. Never surface as an error to the viewer.
      return false;
    }
  }

  /// My real profile viewers, most recent first.
  Future<List<ProfileViewer>> fetchMyViewers(String uid) async {
    final snap = await _notifications(
      uid,
    ).where('type', isEqualTo: 'profile_view').limit(100).get();
    return aggregateViewers(
      snap.docs.map((doc) {
        final d = doc.data();
        return (
          viewerId: d['actorId'] as String? ?? '',
          viewerName: d['actorName'] as String? ?? '',
          viewerPhoto: d['actorPhoto'] as String?,
          at:
              (d['createdAt'] as Timestamp?)?.toDate() ??
              DateTime.fromMillisecondsSinceEpoch(0),
        );
      }),
      myUid: uid,
    );
  }

  // ---------------- skill endorsement offers ----------------

  static String _skillSlug(String skill) =>
      skill.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

  /// A connection offers to endorse one of [targetId]'s listed
  /// skills. One live offer per endorser+skill (deterministic id).
  /// The endorsement itself is only created when the target accepts
  /// and the endorser then approves — consent on both sides.
  Future<bool> offerEndorsement({
    required String endorserId,
    required String endorserName,
    String? endorserPhoto,
    required String targetId,
    required String skill,
  }) async {
    final id = 'endorsement_offer_${endorserId}_${_skillSlug(skill)}';
    try {
      await _notifications(targetId).doc(id).set({
        'title': '$endorserName offered to endorse your ${skill.trim()} skill',
        'body': skill.trim(),
        'route': '/retention',
        'read': false,
        'actorId': endorserId,
        'actorName': endorserName,
        'actorPhoto': endorserPhoto,
        'type': 'endorsement_offer',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return true;
    } on FirebaseException {
      return false;
    }
  }

  /// Offers waiting for me (unread endorsement_offer notifications).
  Future<
    List<
      ({
        String docId,
        String endorserId,
        String endorserName,
        String? endorserPhoto,
        String skill,
      })
    >
  >
  fetchEndorsementOffers(String uid) async {
    final snap = await _notifications(
      uid,
    ).where('type', isEqualTo: 'endorsement_offer').limit(50).get();
    final offers =
        <
          ({
            String docId,
            String endorserId,
            String endorserName,
            String? endorserPhoto,
            String skill,
          })
        >[];
    for (final doc in snap.docs) {
      final d = doc.data();
      if (d['read'] == true) continue;
      final endorserId = d['actorId'] as String? ?? '';
      final skill = (d['body'] as String? ?? '').trim();
      if (endorserId.isEmpty || skill.isEmpty) continue;
      offers.add((
        docId: doc.id,
        endorserId: endorserId,
        endorserName: d['actorName'] as String? ?? 'Talaash member',
        endorserPhoto: d['actorPhoto'] as String?,
        skill: skill,
      ));
    }
    return offers;
  }

  /// Accepting an offer creates the standard pending endorsement
  /// request (studentId = me, as rules require) and marks the offer
  /// read. The endorser approves it in the Endorsements screen.
  Future<void> acceptEndorsementOffer({
    required String uid,
    required String myName,
    required String offerDocId,
    required String endorserId,
    required String endorserName,
    required String skill,
  }) async {
    final slug = skill.trim().toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]+'),
      '-',
    );
    await db.collection('endorsements').doc('${uid}_${endorserId}_$slug').set({
      'studentId': uid,
      'studentName': myName,
      'skill': skill.trim(),
      'endorserId': endorserId,
      'endorserName': endorserName,
      'status': 'pending',
      'note': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await _notifications(uid).doc(offerDocId).update({
      'read': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> declineEndorsementOffer(String uid, String offerDocId) =>
      _notifications(uid).doc(offerDocId).update({
        'read': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
