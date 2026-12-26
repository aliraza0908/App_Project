import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import 'admin_log.dart';

/// Admin ban / unban, enforced for real:
/// - users/{uid}.banned + accountStatus are set here,
/// - firestore.rules then blocks every write from that account,
/// - the app signs the account out at login / app entry with the
///   reason recorded here,
/// - the action is written to admin_logs.
/// Admins cannot be banned from the app (rules enforce this too).
Future<void> setUserBanned(
  BuildContext context, {
  required String uid,
  required String name,
  required bool banned,
}) async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null) {
    toast(context, 'Please sign in again as an admin.');
    return;
  }
  if (uid == me.uid) {
    toast(context, 'You cannot ban your own account.');
    return;
  }
  // Never ban another admin from the app.
  try {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    if (doc.data()?['role'] == 'admin') {
      if (context.mounted) {
        toast(
          context,
          'Admin accounts cannot be banned from the app. Use Firebase Console.',
        );
      }
      return;
    }
  } catch (_) {
    if (context.mounted) {
      toast(context, 'Could not load this user. Please try again.');
    }
    return;
  }
  if (!context.mounted) return;

  var reason = '';
  if (banned) {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Ban $name?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'They will be signed out, blocked from signing back in, '
              'and unable to post, message, apply or pay. The reason '
              'is shown to them on the suspension screen.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Reason (shown to the user)',
                hintText: 'e.g. Repeated spam posts after warnings',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade600),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ban user'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    reason = controller.text.trim();
  } else {
    final ok = await confirmAction(
      context,
      title: 'Unban $name?',
      message:
          'They will be able to sign in and use Talaash again immediately.',
      confirmLabel: 'Unban user',
      destructive: false,
    );
    if (!ok || !context.mounted) return;
  }

  try {
    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'banned': banned,
      'accountStatus': banned ? 'banned' : 'active',
      'banReason': banned ? reason : '',
      'bannedAt': FieldValue.serverTimestamp(),
      'bannedBy': me.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    final logged = await AdminLog.record(
      action: banned ? 'ban_user' : 'unban_user',
      targetType: 'user',
      targetId: uid,
      details: banned ? '$name${reason.isEmpty ? '' : ' — $reason'}' : name,
    );
    if (context.mounted) {
      toast(
        context,
        banned
            ? (logged
                  ? '$name has been banned'
                  : '$name has been banned (activity log could not be written)')
            : (logged
                  ? '$name has been unbanned'
                  : '$name has been unbanned (activity log could not be written)'),
      );
    }
  } catch (_) {
    if (context.mounted) {
      toast(
        context,
        banned
            ? 'Could not ban this user. Check your admin access and connection.'
            : 'Could not unban this user. Check your admin access and connection.',
      );
    }
  }
}
