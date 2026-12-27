import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_base.dart';

/// Product-level collections (all real Firestore data, no seeds):
/// - endorsements/{id}            teacher endorsement of a student skill
/// - follows/{followerId_targetId}
/// - applications/{id}/milestones/{id}
/// - premiumSubscriptions/{id}    manual payment + admin activation
/// Denormalized counters live on users/{uid} (followers, following,
/// profileViews, endorsements), gigs/{id} (views, applicationsCount,
/// savesCount) and posts/{id} (reposts). firestore.rules only allows
/// +-1 counter moves by other signed-in users, so nobody can inflate
/// their own numbers.
class ProductRepository extends FirestoreRepository {
  // ---------------- Endorsements ----------------
  CollectionReference<Map<String, dynamic>> get _endorsements =>
      db.collection('endorsements');

  Stream<List<Map<String, dynamic>>> watchEndorsementsFor(String uid) {
    // Two queries (as student, as endorser) merged client-side; each
    // is index-free equality on one field.
    final controller = StreamController<List<Map<String, dynamic>>>();
    var asStudent = <Map<String, dynamic>>[];
    var asEndorser = <Map<String, dynamic>>[];
    void emit() {
      final byId = <String, Map<String, dynamic>>{};
      for (final d in [...asStudent, ...asEndorser]) {
        byId[d['_id'] as String] = d;
      }
      if (!controller.isClosed) {
        controller.add(sortedByCreatedDesc(byId.values.toList()));
      }
    }

    final subs = [
      _endorsements.where('studentId', isEqualTo: uid).snapshots().listen(
          (s) { asStudent = s.docs.map(withId).toList(); emit(); },
          onError: (_) {}),
      _endorsements.where('endorserId', isEqualTo: uid).snapshots().listen(
          (s) { asEndorser = s.docs.map(withId).toList(); emit(); },
          onError: (_) {}),
    ];
    controller.onCancel = () async {
      for (final s in subs) {
        await s.cancel();
      }
    };
    return controller.stream;
  }

  /// Admin stream: every pending endorsement request.
  Stream<List<Map<String, dynamic>>> watchPendingEndorsements() =>
      _endorsements
          .where('status', isEqualTo: 'pending')
          .snapshots()
          .map((s) => sortedByCreatedDesc(s.docs.map(withId).toList()));

  Future<String> requestEndorsement({
    required String studentId,
    required String studentName,
    required String skill,
    required String endorserId,
    required String endorserName,
  }) async {
    // Deterministic id: one request per student+endorser+skill,
    // duplicates hit the update rule and are denied.
    final slug = skill.trim().toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]+'),
      '-',
    );
    final ref = _endorsements.doc('${studentId}_${endorserId}_$slug');
    await ref.set({
      'studentId': studentId,
      'studentName': studentName,
      'skill': skill.trim(),
      'endorserId': endorserId,
      'endorserName': endorserName,
      'status': 'pending',
      'note': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Endorser/admin decision. On approve, the student's endorsement
  /// counter moves +1 in the same batch (rules allow exactly that).
  Future<void> decideEndorsement(
    String id, {
    required String status, // approved | declined
    required String studentId,
    required String decidedBy,
    String note = '',
  }) async {
    final batch = db.batch();
    batch.update(_endorsements.doc(id), {
      'status': status,
      'note': note,
      'decidedBy': decidedBy,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (status == 'approved') {
      batch.update(db.collection('users').doc(studentId), {
        'endorsements': FieldValue.increment(1),
        'lastEndorsementId': id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  // ---------------- Follows + counters ----------------
  CollectionReference<Map<String, dynamic>> get _follows =>
      db.collection('follows');

  Stream<Set<String>> watchFollowing(String uid) => _follows
      .where('followerId', isEqualTo: uid)
      .snapshots()
      .map((s) => s.docs
          .map((d) => d.data()['targetId'] as String? ?? '')
          .where((t) => t.isNotEmpty)
          .toSet());

  /// targetId -> muted, for everyone [uid] follows. A muted author
  /// stays followed but sends this user no follower notifications.
  Stream<Map<String, bool>> watchFollowingStates(String uid) => _follows
      .where('followerId', isEqualTo: uid)
      .snapshots()
      .map((s) => {
            for (final d in s.docs)
              if ((d.data()['targetId'] as String? ?? '').isNotEmpty)
                d.data()['targetId'] as String: d.data()['muted'] == true,
          });

  /// Real follower uids of a user/company page — used to notify
  /// followers when a company publishes a post or project.
  Stream<Set<String>> watchFollowers(String uid) => _follows
      .where('targetId', isEqualTo: uid)
      .snapshots()
      .map((s) => s.docs
          .map((d) => d.data()['followerId'] as String? ?? '')
          .where((t) => t.isNotEmpty)
          .toSet());

  /// followerId -> muted, for [uid]'s followers. Muted followers
  /// still count as followers; they are only skipped when the
  /// author fans out follower notifications.
  Stream<Map<String, bool>> watchFollowerStates(String uid) => _follows
      .where('targetId', isEqualTo: uid)
      .snapshots()
      .map((s) => {
            for (final d in s.docs)
              if ((d.data()['followerId'] as String? ?? '').isNotEmpty)
                d.data()['followerId'] as String: d.data()['muted'] == true,
          });

  /// Mute/unmute an author's follower notifications without
  /// unfollowing. Rules allow the follower to change only `muted`.
  Future<void> setMuted(String followerId, String targetId, bool muted) =>
      _follows.doc('${followerId}_$targetId').update({
        'muted': muted,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> setFollow(String followerId, String targetId, bool follow) async {
    final ref = _follows.doc('${followerId}_$targetId');
    // Idempotent: re-following an existing record would be an
    // update, which rules deny (only `muted` may change), and
    // deleting a missing record is denied too. Stale local state
    // must not surface as a permission-denied banner.
    final existing = await ref.get();
    if (follow == existing.exists) return;
    final batch = db.batch();
    if (follow) {
      batch.set(ref, {
        'followerId': followerId,
        'targetId': targetId,
        'muted': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      batch.delete(ref);
    }
    final delta = follow ? 1 : -1;
    batch.update(db.collection('users').doc(targetId), {
      'followers': FieldValue.increment(delta),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  /// One profile view per viewer per day is enforced client-side by
  /// the store; the counter itself only ever moves +1 per write and
  /// never by the profile owner (rules).
  Future<void> recordProfileView(String targetId) =>
      db.collection('users').doc(targetId).update({
        'profileViews': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// One search appearance: the searcher moves the found person's
  /// counter +1 (never their own; rules enforce both).
  Future<void> recordSearchAppearance(String targetId) =>
      db.collection('users').doc(targetId).update({
        'searchAppearances': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// One feed impression on someone else's post (+1, rules-held).
  Future<void> recordPostImpression(String postId) =>
      db.collection('posts').doc(postId).update({
        'impressions': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  // ---------------- Gig analytics counters ----------------
  Future<void> recordGigView(String gigId) =>
      db.collection('gigs').doc(gigId).update({
        'views': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> recordGigApplication(String gigId) =>
      db.collection('gigs').doc(gigId).update({
        'applicationsCount': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> recordGigSave(String gigId, bool saved) =>
      db.collection('gigs').doc(gigId).update({
        'savesCount': FieldValue.increment(saved ? 1 : -1),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  // ---------------- Reposts ----------------
  Future<void> recordRepost(String postId) =>
      db.collection('posts').doc(postId).update({
        'reposts': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  // ---------------- Order milestones ----------------
  CollectionReference<Map<String, dynamic>> _milestones(String applicationId) =>
      db.collection('applications').doc(applicationId).collection('milestones');

  Stream<List<Map<String, dynamic>>> watchMilestones(String applicationId) =>
      _milestones(applicationId)
          .snapshots()
          .map((s) => sortedByCreatedDesc(s.docs.map(withId).toList())
            ..sort((a, b) {
              DateTime at(Map<String, dynamic> d) =>
                  (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0);
              return at(a).compareTo(at(b));
            }));

  Future<String> proposeMilestone(
    String applicationId, {
    required String title,
    required String proposedBy,
    required String proposedByName,
  }) async {
    final ref = await _milestones(applicationId).add({
      'title': title.trim(),
      'status': 'proposed',
      'proposedBy': proposedBy,
      'proposedByName': proposedByName,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> setMilestoneStatus(
          String applicationId, String milestoneId, String status) =>
      _milestones(applicationId).doc(milestoneId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  // ---------------- Premium subscriptions ----------------
  CollectionReference<Map<String, dynamic>> get _premium =>
      db.collection('premiumSubscriptions');

  Stream<List<Map<String, dynamic>>> watchMyPremium(String uid) => _premium
      .where('userId', isEqualTo: uid)
      .snapshots()
      .map((s) => sortedByCreatedDesc(s.docs.map(withId).toList()));

  Stream<List<Map<String, dynamic>>> watchPendingPremium() => _premium
      .where('status', isEqualTo: 'pending_verification')
      .snapshots()
      .map((s) => sortedByCreatedDesc(s.docs.map(withId).toList()));

  Future<String> createPremiumSubscription({
    required String userId,
    required String userName,
    required String planId,
    required int amount,
  }) async {
    final ref = await _premium.add({
      'userId': userId,
      'userName': userName,
      'planId': planId,
      'amount': amount,
      'status': 'pending_payment',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> submitPremiumPayment(
    String id, {
    required String paymentMethod,
    required String paymentNumber,
    required String tid,
    required String screenshotUrl,
    required String submittedBy,
  }) async {
    // Claim the TID in the shared create-only registry first, so
    // one receipt can never fund two payments (rules enforce it).
    final claimRef = db.collection('paymentTids').doc(tid.trim());
    await claimRef.set({
      'uid': submittedBy,
      'subscriptionId': id,
      'createdAt': FieldValue.serverTimestamp(),
    });
    try {
      await _premium.doc(id).update({
        'status': 'pending_verification',
        'paymentMethod': paymentMethod,
        'paymentNumber': paymentNumber,
        'tid': tid,
        'screenshotUrl': screenshotUrl,
        'submittedBy': submittedBy,
        'submittedAt': FieldValue.serverTimestamp(),
        'rejectionNote': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      try {
        await claimRef.delete();
      } catch (_) {}
      rethrow;
    }
  }

  /// Admin activation after TID verification: subscription becomes
  /// active and the user profile carries premiumUntil for badges.
  Future<void> activatePremium(
    String id, {
    required String userId,
    required String verifiedBy,
    required DateTime expiresAt,
  }) async {
    final batch = db.batch();
    batch.update(_premium.doc(id), {
      'status': 'active',
      'verifiedBy': verifiedBy,
      'activatedAt': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(expiresAt),
      'rejectionNote': '',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.update(db.collection('users').doc(userId), {
      'premiumUntil': Timestamp.fromDate(expiresAt),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> rejectPremium(
    String id, {
    required String verifiedBy,
    required String rejectionNote,
  }) =>
      _premium.doc(id).update({
        'status': 'pending_payment',
        'verifiedBy': verifiedBy,
        'rejectionNote': rejectionNote,
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
