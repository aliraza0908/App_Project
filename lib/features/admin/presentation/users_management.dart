import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/member_directory.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import 'ban_actions.dart';
import 'verification_actions.dart';

class UsersManagementPage extends StatelessWidget {
  const UsersManagementPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TPage(
      title: 'User management',
      subtitle: 'Review community members and safety status.',
      tag: 'ADMIN / USERS',
      children: [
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
