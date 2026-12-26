import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Admin activity log (admin_logs collection).
///
/// Every admin action taken in the app records one immutable entry:
/// who did it, what they did, and what it targeted. firestore.rules
/// lets only admins read the log, lets an admin create entries only
/// in their own name, and forbids editing or deleting history.
///
/// Other admin surfaces (e.g. the endorsements/premium queue) should
/// call [AdminLog.record] after a successful action too.
class AdminLog {
  AdminLog._();

  /// Records one admin action. Returns false when the entry could
  /// not be written (offline / rules not deployed yet) so the caller
  /// can warn instead of silently losing the audit trail. The action
  /// itself has already happened by the time this is called.
  static Future<bool> record({
    required String action,
    String targetType = '',
    String targetId = '',
    String details = '',
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;
      String clip(String value, int max) =>
          value.length <= max ? value : value.substring(0, max);
      await FirebaseFirestore.instance.collection('admin_logs').add({
        'adminId': user.uid,
        if (user.email != null) 'adminEmail': user.email,
        'action': clip(action, 60),
        if (targetType.isNotEmpty) 'targetType': clip(targetType, 50),
        if (targetId.isNotEmpty) 'targetId': clip(targetId, 200),
        if (details.isNotEmpty) 'details': clip(details, 500),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Live log, newest first (admin-only per firestore.rules).
  static Stream<List<Map<String, dynamic>>> watch({int limit = 100}) {
    return FirebaseFirestore.instance
        .collection('admin_logs')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => [
            for (final doc in snap.docs) {'_id': doc.id, ...doc.data()},
          ],
        );
  }
}

/// Human label for a logged action code.
String adminActionLabel(String action) => switch (action) {
  'ban_user' => 'Banned user',
  'unban_user' => 'Unbanned user',
  'approve_verification' => 'Approved verification',
  'reject_verification' => 'Rejected verification',
  'remove_verification' => 'Removed verification tick',
  'resolve_report' => 'Resolved report',
  'reopen_report' => 'Reopened report',
  'remove_post' => 'Removed post',
  'delete_project' => 'Deleted project',
  'set_project_status' => 'Changed project status',
  'verify_payment' => 'Verified payment (escrow funded)',
  'reject_payment' => 'Rejected payment',
  'mark_payout_paid' => 'Marked payout paid',
  'resolve_dispute_release' => 'Resolved dispute: released to seller',
  'resolve_dispute_refund' => 'Resolved dispute: refunded to payer',
  'resolve_dispute_keep' => 'Resolved dispute: escrow kept',
  'platform_setting' => 'Changed platform setting',
  'approve_opportunity' => 'Approved opportunity',
  'reject_opportunity' => 'Rejected opportunity',
  'remove_opportunity' => 'Removed opportunity',
  'view_data_center' => 'Opened data center',
  'view_user_data' => 'Viewed user data',
  'export_data' => 'Exported data',
  _ => action,
};
