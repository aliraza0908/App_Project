import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../features/referral/domain/referral_logic.dart';
import 'firestore_base.dart';

/// Referral data (rules: referralCodes + referrals collections):
/// - referralCodes/{CODE} {uid, createdAt} — unique code claim, like
///   usernames. Signed-in read so an invite code can be resolved.
/// - referrals/{referredUid} — one attribution per account, created by
///   the referred member; referrer/referred/admin read; admin clears
///   or rejects flagged rows. First attribution wins.
/// - users/{me}/private/referral — my code, leaderboard opt-in mirror,
///   badge and Premium days granted (owner-only).
/// - users/{me}.referralLeaderboardOptIn — public opt-in flag for the
///   leaderboard (same pattern as retention leaderboardOptIn).
/// Invited clicks are counted on the web invite link (/r/CODE); the app
/// shows joined/verified from real referral rows + referred profiles.
class ReferralRepository extends FirestoreRepository {
  DocumentReference<Map<String, dynamic>> _privateDoc(String uid) =>
      db.collection('users').doc(uid).collection('private').doc('referral');

  static const _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  String _randomCode(String name) {
    final prefix = name.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');
    final head = prefix.length >= 3 ? prefix.substring(0, 4) : 'TAL';
    final rand = Random.secure();
    final suffix = List.generate(
      6,
      (_) => _alphabet[rand.nextInt(_alphabet.length)],
    ).join();
    return '$head$suffix';
  }

  /// My referral code, claiming a unique one on first use.
  Future<String> ensureCode(String uid, String name) async {
    final snap = await _privateDoc(uid).get();
    final existing = snap.data()?['code'] as String?;
    if (existing != null && isReferralCode(existing)) return existing;
    for (var attempt = 0; attempt < 8; attempt++) {
      final code = _randomCode(name);
      try {
        final batch = db.batch();
        batch.set(db.collection('referralCodes').doc(code), {
          'uid': uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
        batch.set(_privateDoc(uid), {
          'code': code,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        await batch.commit();
        return code;
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied' && e.code != 'already-exists') {
          rethrow;
        }
        // Code taken (create on existing doc is an update rules deny): retry.
      }
    }
    throw StateError('Could not create a referral code. Please try again.');
  }

  Future<
    ({
      String code,
      bool leaderboardOptIn,
      String? badge,
      int premiumDaysGranted,
      DateTime? premiumUntil,
    })
  >
  loadOwnState(String uid, String name) async {
    final code = await ensureCode(uid, name);
    final data = (await _privateDoc(uid).get()).data() ?? const {};
    return (
      code: code,
      leaderboardOptIn: data['leaderboardOptIn'] as bool? ?? false,
      badge: data['badge'] as String?,
      premiumDaysGranted: (data['premiumDaysGranted'] as num?)?.toInt() ?? 0,
      premiumUntil: (data['premiumUntil'] as Timestamp?)?.toDate(),
    );
  }

  Future<void> setLeaderboardOptIn(String uid, bool value) async {
    final batch = db.batch();
    batch.set(_privateDoc(uid), {
      'leaderboardOptIn': value,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(db.collection('users').doc(uid), {
      'referralLeaderboardOptIn': value,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }

  /// Referrals I made, newest first (real rows only).
  Future<List<Map<String, dynamic>>> myReferrals(String uid) async {
    final snap = await db
        .collection('referrals')
        .where('referrerId', isEqualTo: uid)
        .limit(100)
        .get();
    return sortedByCreatedDesc(snap.docs.map(withId).toList());
  }

  /// A referred member counts verified when email-verified and not
  /// pending/rejected on student-card or company approval.
  static bool isVerifiedProfile(Map<String, dynamic>? user) {
    if (user == null) return false;
    if (user['banned'] == true) return false;
    final status = user['verificationStatus'] as String?;
    if (status == 'pending' || status == 'rejected') return false;
    final company = user['companyStatus'] as String?;
    if (company == 'pending' || company == 'rejected') return false;
    return user['emailVerified'] == true ||
        status == 'approved' ||
        status == 'verified' ||
        user['verified'] == true;
  }

  /// Sync badge + Premium days from the real verified, unflagged count.
  /// Idempotent; safe on every page load. Returns verified count.
  Future<int> syncRewards(String uid) async {
    final rows = await myReferrals(uid);
    final countable = rows.where(
      (r) =>
          r['flagStatus'] == 'clear' || r['flagStatus'] == 'cleared_by_admin',
    );
    var verified = 0;
    for (final row in countable) {
      final referredId = row['referredId'] as String?;
      if (referredId == null) continue;
      final user = (await db.collection('users').doc(referredId).get()).data();
      if (isVerifiedProfile(user)) verified++;
    }
    final state = (await _privateDoc(uid).get()).data() ?? const {};
    final granted = (state['premiumDaysGranted'] as num?)?.toInt() ?? 0;
    final earned = premiumDaysFor(verified);
    final badge = milestoneFor(verified)?.badge;
    final update = <String, dynamic>{
      'badge': badge,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (earned > granted) {
      final current = (state['premiumUntil'] as Timestamp?)?.toDate();
      final base = (current != null && current.isAfter(DateTime.now()))
          ? current
          : DateTime.now();
      update['premiumUntil'] = Timestamp.fromDate(
        base.add(Duration(days: earned - granted)),
      );
      update['premiumDaysGranted'] = earned;
    }
    await _privateDoc(uid).set(update, SetOptions(merge: true));
    return verified;
  }

  /// Attribute my new account to an invite code (once; first wins).
  /// Returns null on success, or a plain error message.
  Future<String?> claimInvite({
    required String uid,
    required String code,
    required String myEmail,
    String? myRollNumber,
  }) async {
    final normalized = normalizeReferralCode(code);
    if (!isReferralCode(normalized)) return 'Enter a valid invite code.';
    final claim = await db.collection('referralCodes').doc(normalized).get();
    final referrerId = claim.data()?['uid'] as String?;
    if (referrerId == null) return 'That invite code was not found.';
    if (referrerId == uid) return 'You cannot use your own invite code.';
    final mine = await db.collection('referrals').doc(uid).get();
    if (mine.exists) return 'Your account already has an invite recorded.';

    final referrer =
        (await db.collection('users').doc(referrerId).get()).data() ?? const {};
    String local(String? e) =>
        (e ?? '').split('@').first.replaceAll(RegExp(r'[^a-z0-9]'), '');
    final flags = referralFlags(
      sameRollAsReferrer:
          myRollNumber != null &&
          referrer['rollNumber'] != null &&
          myRollNumber.toUpperCase() ==
              (referrer['rollNumber'] as String).toUpperCase(),
      emailLocalMatchesReferrer:
          local(myEmail).isNotEmpty &&
          local(myEmail) == local(referrer['email'] as String?),
    );
    await db.collection('referrals').doc(uid).set({
      'referrerId': referrerId,
      'referredId': uid,
      'code': normalized,
      'flags': flags,
      'flagStatus': flags.isEmpty ? 'clear' : 'flagged',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return null;
  }

  /// Opt-in leaderboard ranked by verified referrals (real rows).
  Future<List<({String name, String place, int verified, bool isMe})>>
  leaderboard(String uid) async {
    final opted = await db
        .collection('users')
        .where('referralLeaderboardOptIn', isEqualTo: true)
        .limit(100)
        .get();
    final out = <({String name, String place, int verified, bool isMe})>[];
    for (final doc in opted.docs) {
      final rows = await db
          .collection('referrals')
          .where('referrerId', isEqualTo: doc.id)
          .limit(100)
          .get();
      var verified = 0;
      for (final row in rows.docs) {
        final data = row.data();
        if (data['flagStatus'] != 'clear' &&
            data['flagStatus'] != 'cleared_by_admin') {
          continue;
        }
        final referredId = data['referredId'] as String?;
        if (referredId == null) continue;
        final user = (await db.collection('users').doc(referredId).get())
            .data();
        if (isVerifiedProfile(user)) verified++;
      }
      final u = doc.data();
      if (verified > 0 || doc.id == uid) {
        out.add((
          name: (u['name'] as String?) ?? 'Member',
          place:
              (u['institute'] as String?) ??
              (u['companyName'] as String?) ??
              '',
          verified: verified,
          isMe: doc.id == uid,
        ));
      }
    }
    out.sort((a, b) => b.verified.compareTo(a.verified));
    return out.take(20).toList();
  }
}
