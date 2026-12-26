import 'package:flutter/material.dart';

import '../../../core/parity.dart';
import '../../../data/member_directory.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import 'admin_log.dart';

/// Admin verification decision with confirmation. Rejecting
/// requires SELECTING a reason (Blurry photo / Old or expired card
/// / Name does not match / Roll number does not match / Other +
/// note); the composed reason is stored as
/// verificationRejectionReason in the same profile write, so the
/// student sees exactly why on their profile and can resubmit.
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
  final reason = await _selectRejectionReason(context, member);
  if (reason == null || !context.mounted) return;
  try {
    await s.adminSetVerified(member, false, rejectionReason: reason);
    await AdminLog.record(
      action: member.verified ? 'remove_verification' : 'reject_verification',
      targetType: 'user',
      targetId: member.uid ?? '',
      details: '${member.name} — $reason',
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

/// Reason-select dialog: one of [VerificationRejection.reasons]
/// must be picked; "Other" also needs a note. Returns the composed
/// student-facing reason, or null when cancelled/invalid.
Future<String?> _selectRejectionReason(
  BuildContext context,
  TMember member,
) async {
  String? selected;
  final noteController = TextEditingController();
  String? error;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(
          member.verified
              ? 'Remove verification tick?'
              : 'Reject verification request?',
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                member.verified
                    ? 'The blue tick will be removed from ${member.name}. '
                          'Select the reason they will see.'
                    : '${member.name} will see the selected reason and '
                          'can submit again.',
              ),
              const SizedBox(height: 8),
              RadioGroup<String>(
                groupValue: selected,
                onChanged: (v) => setState(() {
                  selected = v;
                  error = null;
                }),
                child: Column(
                  children: [
                    for (final reason in VerificationRejection.reasons)
                      RadioListTile<String>(
                        value: reason,
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(reason),
                      ),
                  ],
                ),
              ),
              TextField(
                controller: noteController,
                maxLines: 2,
                maxLength: 300,
                decoration: InputDecoration(
                  labelText: selected == VerificationRejection.other
                      ? 'Note (required for Other)'
                      : 'Note (optional)',
                  hintText: 'Anything the student should fix',
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 6),
                Text(error!, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade600),
            onPressed: () {
              final problem = VerificationRejection.error(
                selected,
                noteController.text,
              );
              if (problem != null) {
                setState(() => error = problem);
                return;
              }
              Navigator.pop(ctx, true);
            },
            child: Text(member.verified ? 'Remove tick' : 'Reject request'),
          ),
        ],
      ),
    ),
  );
  if (confirmed != true) return null;
  return VerificationRejection.compose(selected, noteController.text);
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
