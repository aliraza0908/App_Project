import 'package:flutter/material.dart';

import '../../../data/member_directory.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import 'admin_log.dart';

/// Admin verification decision with confirmation. Rejecting asks for
/// a reason, stored as verificationRejectionReason so the student
/// sees why on their profile and can submit again.
Future<void> decideVerification(
  BuildContext context,
  TMember member,
  bool approve,
) async {
  final s = TalaashScope.of(context);
  if (approve) {
    final ok = await confirmAction(
      context,
      title: 'Approve verification?',
      message:
          '${member.name} will get the blue verification tick across Talaash.',
      confirmLabel: 'Approve',
      destructive: false,
    );
    if (!ok || !context.mounted) return;
    try {
      await s.adminSetVerified(member, true);
      await MemberDirectory.updateOwnProfile(member.uid, {
        'verificationRejectionReason': '',
      });
      await AdminLog.record(
        action: 'approve_verification',
        targetType: 'user',
        targetId: member.uid ?? '',
        details: member.name,
      );
      if (context.mounted) toast(context, '${member.name} is now verified');
    } catch (_) {
      if (context.mounted) {
        toast(context, 'Could not approve. Please try again.');
      }
    }
    return;
  }
  final reasonController = TextEditingController();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(
        member.verified
            ? 'Remove verification tick?'
            : 'Reject verification request?',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            member.verified
                ? 'The blue tick will be removed from ${member.name}.'
                : '${member.name} will see your reason and can submit again.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: reasonController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Reason for the student',
              hintText: 'e.g. Student ID does not match the profile name',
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
          child: Text(member.verified ? 'Remove tick' : 'Reject request'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final reason = reasonController.text.trim();
  if (!member.verified && reason.isEmpty) {
    toast(context, 'Reject karne ki wajah likhein.');
    return;
  }
  try {
    await s.adminSetVerified(member, false);
    if (reason.isNotEmpty) {
      await MemberDirectory.updateOwnProfile(member.uid, {
        'verificationRejectionReason': reason,
      });
    }
    await AdminLog.record(
      action: member.verified ? 'remove_verification' : 'reject_verification',
      targetType: 'user',
      targetId: member.uid ?? '',
      details: reason.isEmpty ? member.name : '${member.name} — $reason',
    );
    if (context.mounted) {
      toast(
        context,
        member.verified ? 'Tick removed' : 'Verification request rejected',
      );
    }
  } catch (_) {
    if (context.mounted) toast(context, 'Could not update. Please try again.');
  }
}

/// Admin company-page decision: pending companies cannot publish
/// until approved (rules-enforced).
Future<void> decideCompany(
  BuildContext context,
  TMember member,
  bool approve,
) async {
  final ok = await confirmAction(
    context,
    title: approve ? 'Approve company page?' : 'Reject company page?',
    message: approve
        ? '${member.company.isNotEmpty ? member.company : member.name} will be able to post opportunities and gigs.'
        : '${member.company.isNotEmpty ? member.company : member.name} will stay unable to post.',
    confirmLabel: approve ? 'Approve' : 'Reject',
    destructive: !approve,
  );
  if (!ok || !context.mounted) return;
  try {
    await MemberDirectory.updateOwnProfile(member.uid, {
      'companyStatus': approve ? 'approved' : 'rejected',
      if (approve) 'verified': true,
    });
    await AdminLog.record(
      action: approve ? 'approve_company' : 'reject_company',
      targetType: 'user',
      targetId: member.uid ?? '',
      details: member.name,
    );
    if (context.mounted) {
      toast(context, approve ? 'Company approved' : 'Company rejected');
    }
  } catch (_) {
    if (context.mounted) toast(context, 'Could not update. Please try again.');
  }
}
