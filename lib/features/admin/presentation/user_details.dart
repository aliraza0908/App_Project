import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/member_directory.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import 'verification_actions.dart';

/// Admin view of one member. There is deliberately NO restrict/ban
/// button here: account restriction cannot be enforced from the app
/// alone (it needs Firestore rules / a server), so the UI must not
/// pretend it can.
class UserDetailsPage extends StatelessWidget {
  const UserDetailsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final m = s.members.where((x) => x.id == s.activeMemberId).firstOrNull;
    if (m == null) {
      return TPage(
        title: 'User not found',
        subtitle: 'This member may no longer exist.',
        tag: 'ADMIN / USER DETAILS',
        children: [
          EmptyState(
            icon: Icons.person_search_outlined,
            title: 'User not found',
            message: 'Go back to user management and pick a member.',
            ctaLabel: 'Manage users',
            onCta: () => Nav.replace(context, 'users_management'),
          ),
        ],
      );
    }
    return TPage(
      title: 'Review ${m.name}',
      subtitle: 'Profile and verification details for this member.',
      tag: 'ADMIN / USER DETAILS',
      children: [
        FutureBuilder<Map<String, dynamic>?>(
          future: MemberDirectory.fetchProfile(m.uid),
          builder: (context, snap) {
            final doc = snap.data;
            final note = (doc?['verificationNote'] as String?)?.trim() ?? '';
            final role = (doc?['role'] as String?) ?? m.role;
            final headline = (doc?['headline'] as String?)?.trim() ?? '';
            final university = (doc?['university'] as String?)?.trim() ?? '';
            final discoverable = doc?['discoverable'] != false;
            return TCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      avatar(m.name, photoUrl: m.photoUrl),
                      const SizedBox(width: 10),
                      Expanded(child: tTitle(m.name)),
                      if (m.verified) verifiedTick(size: 22),
                    ],
                  ),
                  space,
                  secondary(
                    [
                      if (headline.isNotEmpty)
                        headline
                      else if (m.skill.isNotEmpty)
                        m.skill,
                      if (m.semester > 0) 'Semester ${m.semester}',
                      if (university.isNotEmpty) university,
                    ].join(' · '),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      if (role.isNotEmpty) tag(role),
                      tag(
                        m.verified
                            ? 'Verified'
                            : 'Verification: ${m.verificationStatus}',
                      ),
                      tag(
                        discoverable ? 'Discoverable' : 'Hidden from discovery',
                      ),
                    ],
                  ),
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Verification ID note',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 5),
                    SelectableText(note),
                  ],
                ],
              ),
            );
          },
        ),
        if (m.verificationStatus == 'pending' && !m.verified) ...[
          TButton(
            'Approve verification',
            icon: Icons.verified_rounded,
            onTap: () => decideVerification(context, m, true),
          ),
          space,
          TButton(
            'Reject verification',
            outline: true,
            icon: Icons.cancel_outlined,
            onTap: () => decideVerification(context, m, false),
          ),
          space,
        ],
        if (m.verified) ...[
          TButton(
            'Remove verification tick',
            outline: true,
            icon: Icons.verified_outlined,
            onTap: () => decideVerification(context, m, false),
          ),
          space,
        ],
        TCard(
          color: Pal.lilac,
          child: secondary(
            'Account restriction is not available in the app yet — it needs server-side enforcement, so no fake restrict button is shown. Use Firebase Console for account-level action.',
          ),
        ),
      ],
    );
  }
}
