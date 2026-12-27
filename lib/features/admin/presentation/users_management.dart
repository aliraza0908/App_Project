import 'package:flutter/material.dart';
import '../../../core/parity.dart';
import '../../../core/router.dart';
import '../../../data/member_directory.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import 'admin_log.dart';
import 'ban_actions.dart';
import 'student_card_image.dart';
import 'verification_actions.dart';

class UsersManagementPage extends StatefulWidget {
  const UsersManagementPage({super.key});
  @override
  State<UsersManagementPage> createState() => _UsersManagementPageState();
}

class _UsersManagementPageState extends State<UsersManagementPage> {
  /// Uids ticked in the student-card queue for bulk approval.
  final _selected = <String>{};
  bool _bulkBusy = false;

  Future<void> _approveSelected(List<TMember> pending) async {
    final s = TalaashScope.of(context);
    final targets = pending
        .where((m) => m.uid != null && _selected.contains(m.uid))
        .toList();
    if (targets.isEmpty || _bulkBusy) return;
    final ok = await confirmAction(
      context,
      title:
          'Approve ${targets.length} student card'
          '${targets.length == 1 ? '' : 's'}?',
      message:
          'Each selected student gets the blue verification tick and '
          'their account becomes active.',
      confirmLabel: 'Approve selected',
      destructive: false,
    );
    if (!ok || !mounted) return;
    setState(() => _bulkBusy = true);
    try {
      final approved = await s.adminApproveVerifications(targets);
      for (final m in targets) {
        await AdminLog.record(
          action: 'approve_verification',
          targetType: 'user',
          targetId: m.uid ?? '',
          details: '${m.name} (bulk approve)',
        );
      }
      if (!mounted) return;
      setState(() => _selected.clear());
      toast(
        context,
        '$approved student card'
        '${approved == 1 ? '' : 's'} approved',
      );
    } catch (_) {
      if (mounted) {
        toast(context, 'Bulk approve failed. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _bulkBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TPage(
      title: 'User management',
      subtitle: 'Review community members and safety status.',
      tag: 'ADMIN / USERS',
      children: [
        Builder(
          builder: (context) {
            // Oldest request first: nobody waits behind newer
            // sign-ups (legacy requests fall back to account age).
            final pending =
                s.members
                    .where(
                      (m) =>
                          m.verificationMethod == 'student_card' &&
                          m.verificationStatus == 'pending' &&
                          !m.verified,
                    )
                    .toList()
                  ..sort(
                    (a, b) => verificationQueueOrder(
                      a.verificationRequestedAt,
                      a.accountCreatedAt,
                      a.uid ?? '',
                      b.verificationRequestedAt,
                      b.accountCreatedAt,
                      b.uid ?? '',
                    ),
                  );
            _selected.removeWhere((uid) => !pending.any((m) => m.uid == uid));
            if (pending.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                sectionHeader(
                  'Student cards · ${pending.length} pending · oldest first',
                ),
                Row(
                  children: [
                    Checkbox(
                      value:
                          pending.isNotEmpty &&
                          pending.every(
                            (m) => m.uid != null && _selected.contains(m.uid),
                          ),
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          _selected.addAll(
                            pending.map((m) => m.uid).whereType<String>(),
                          );
                        } else {
                          _selected.clear();
                        }
                      }),
                    ),
                    const Expanded(child: Text('Select all pending')),
                    FilledButton.icon(
                      onPressed: _selected.isEmpty || _bulkBusy
                          ? null
                          : () => _approveSelected(pending),
                      icon: const Icon(Icons.verified_rounded),
                      label: Text(
                        _bulkBusy
                            ? 'Approving…'
                            : 'Approve selected (${_selected.length})',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final m in pending)
                  TCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Checkbox(
                              value: m.uid != null && _selected.contains(m.uid),
                              onChanged: m.uid == null
                                  ? null
                                  : (v) => setState(() {
                                      if (v == true) {
                                        _selected.add(m.uid!);
                                      } else {
                                        _selected.remove(m.uid);
                                      }
                                    }),
                            ),
                            avatar(m.name, photoUrl: m.photoUrl),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  secondary(
                                    [
                                      if (m.email.isNotEmpty) m.email,
                                      if (m.university.isNotEmpty) m.university,
                                      if (m.degree.isNotEmpty) m.degree,
                                      'Semester ${m.semester}',
                                      if (m.rollNumber.isNotEmpty)
                                        'Roll ${m.rollNumber}',
                                    ].join(' · '),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (m.rollNumber.isNotEmpty &&
                            s.members.any(
                              (x) =>
                                  x.uid != m.uid &&
                                  RollClaim.claimId(
                                        x.university,
                                        x.rollNumber,
                                      ) ==
                                      RollClaim.claimId(
                                        m.university,
                                        m.rollNumber,
                                      ),
                            )) ...[
                          const SizedBox(height: 10),
                          const Text(
                            'Warning: another account uses this roll number at the same institute.',
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        StudentCardImage(member: m),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TButton(
                                'Approve',
                                icon: Icons.verified_rounded,
                                onTap: () =>
                                    decideVerification(context, m, true),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TButton(
                                'Reject',
                                outline: true,
                                icon: Icons.cancel_outlined,
                                onTap: () =>
                                    decideVerification(context, m, false),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        Builder(
          builder: (context) {
            final pendingCompanies = s.members
                .where(
                  (m) => m.role == 'client' && m.companyStatus == 'pending',
                )
                .toList();
            if (pendingCompanies.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                sectionHeader('Companies · ${pendingCompanies.length} pending'),
                for (final m in pendingCompanies)
                  TCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.company.isNotEmpty ? m.company : m.name,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        secondary(
                          [
                            if (m.email.isNotEmpty) m.email,
                            if (m.businessType.isNotEmpty) m.businessType,
                            if (m.industry.isNotEmpty) m.industry,
                            if (m.city.isNotEmpty) m.city,
                          ].join(' · '),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () =>
                                    decideCompany(context, m, true),
                                icon: const Icon(Icons.verified_rounded),
                                label: const Text('Approve company'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    decideCompany(context, m, false),
                                child: const Text('Reject'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        sectionHeader('${s.members.length} members'),
        if (s.members.isEmpty)
          const EmptyState(
            icon: Icons.people_outline,
            title: 'No members yet',
            message: 'Members will appear here as they join Talaash.',
          ),
        StreamBuilder<Map<String, Map<String, dynamic>>>(
          stream: MemberDirectory.watchProfiles(),
          builder: (context, snap) {
            final docs = snap.data ?? const {};
            return Column(
              children: [
                for (final m in s.members)
                  Builder(
                    builder: (context) {
                      final doc = docs[m.uid];
                      final note =
                          (doc?['verificationNote'] as String?)?.trim() ?? '';
                      final role = (doc?['role'] as String?) ?? m.role;
                      final banned =
                          doc?['banned'] == true ||
                          doc?['accountStatus'] == 'banned';
                      return TCard(
                        child: ListTile(
                          leading: avatar(m.name, photoUrl: m.photoUrl),
                          title: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  m.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (m.verified) ...[
                                const SizedBox(width: 5),
                                verifiedTick(),
                              ],
                            ],
                          ),
                          subtitle: Text(
                            [
                              if (m.skill.isNotEmpty) m.skill,
                              if (role.isNotEmpty) role,
                              if (banned) 'Banned',
                              m.verified
                                  ? 'Verified'
                                  : m.verificationStatus == 'pending'
                                  ? 'Verification pending'
                                  : m.verificationStatus == 'rejected'
                                  ? 'Verification rejected'
                                  : 'Active',
                              if (note.isNotEmpty) 'ID note: $note',
                            ].join(' · '),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (m.verificationStatus == 'pending' &&
                                  !m.verified)
                                IconButton(
                                  tooltip: 'Approve verification tick',
                                  icon: const Icon(
                                    Icons.verified_rounded,
                                    color: Color(0xFF1D9BF0),
                                  ),
                                  onPressed: () =>
                                      decideVerification(context, m, true),
                                ),
                              if (m.verificationStatus == 'pending' &&
                                  !m.verified)
                                IconButton(
                                  tooltip: 'Reject verification request',
                                  icon: const Icon(Icons.cancel_outlined),
                                  onPressed: () =>
                                      decideVerification(context, m, false),
                                ),
                              if (m.uid != null && role != 'admin')
                                IconButton(
                                  tooltip: banned ? 'Unban user' : 'Ban user',
                                  icon: Icon(
                                    banned
                                        ? Icons.lock_open_outlined
                                        : Icons.block_outlined,
                                    color: banned ? null : Colors.red.shade600,
                                  ),
                                  onPressed: () => setUserBanned(
                                    context,
                                    uid: m.uid!,
                                    name: m.name,
                                    banned: !banned,
                                  ),
                                ),
                              if (m.verified)
                                IconButton(
                                  tooltip: 'Remove verification tick',
                                  icon: const Icon(Icons.verified_outlined),
                                  onPressed: () =>
                                      decideVerification(context, m, false),
                                ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                          onTap: () {
                            s.activeMemberId = m.id;
                            Nav.go(context, 'user_details');
                          },
                        ),
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
