import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/parity.dart';

/// Thrown when another account already holds the institute+roll
/// claim. [message] is safe to show to the student as-is.
class RollClaimTakenException implements Exception {
  const RollClaimTakenException();
  String get message => RollClaim.duplicateMessage;
  @override
  String toString() => message;
}

/// `rollClaims/{normalizedInstitute}__{normalizedRoll}` — one
/// document per institute+roll pair, owned by the student account
/// that claimed it. The claim is created in the same batch as the
/// profile write that first carries the pair (sign-up or a
/// verification (re)submit), so a duplicate can never slip through
/// between the two writes; firestore.rules recomputes the id from
/// the profile fields and refuses a profile whose claim is missing
/// or owned by someone else. Accounts created before claims
/// existed have no claim document: they keep working, and their
/// next verification submit creates the claim then.
class RollClaims {
  RollClaims._();

  static DocumentReference<Map<String, dynamic>> ref(
    FirebaseFirestore db,
    String claimId,
  ) => db.collection('rollClaims').doc(claimId);

  static Map<String, dynamic> claimDoc(
    String uid,
    String institute,
    String roll,
  ) => {
    'uid': uid,
    'instituteNormalized': RollClaim.normalizeInstitute(institute),
    'rollNormalized': RollClaim.normalizeRoll(roll),
    'createdAt': FieldValue.serverTimestamp(),
  };

  /// True when [claimId] already exists and belongs to [uid];
  /// false when it does not exist yet; null when the claims
  /// collection is not readable yet (rules not published — the
  /// caller then writes the profile without a claim instead of
  /// breaking verification entirely, and the next submit after
  /// publish creates the claim). Throws [RollClaimTakenException]
  /// when another account holds it.
  static Future<bool?> heldByMe(
    FirebaseFirestore db,
    String claimId,
    String uid,
  ) async {
    final DocumentSnapshot<Map<String, dynamic>> snap;
    try {
      snap = await ref(db, claimId).get();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
    if (!snap.exists) return false;
    if (snap.data()?['uid'] == uid) return true;
    throw const RollClaimTakenException();
  }
}
