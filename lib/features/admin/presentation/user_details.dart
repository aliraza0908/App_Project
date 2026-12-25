import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/member_directory.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import 'ban_actions.dart';
import 'verification_actions.dart';

/// Admin view of one member, including real ban/unban: the flag set
/// here is enforced by firestore.rules (writes blocked) and by the
/// login/app-entry guard (signed out with the recorded reason).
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
            final banned =
                doc?['banned'] == true || doc?['accountStatus'] == 'banned';
            final banReason = (doc?['banReason'] as String?)?.trim() ?? '';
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
                      if (banned) tag('Banned'),
                    ],
                  ),
                  if (banned && banReason.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Ban reason',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 5),
                    SelectableText(banReason),
                  ],
                  if (m.verificationMethod == 'student_card') ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Student card',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 5),
                    secondary(
                      [
                        if (m.email.isNotEmpty) m.email,
                        if (university.isNotEmpty) university,
                        if (m.degree.isNotEmpty) m.degree,
                        'Semester ${m.semester}',
                        if (m.rollNumber.isNotEmpty) 'Roll ${m.rollNumber}',
                      ].join(' · '),
                    ),
                    if (m.studentCardUrl.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(
                          m.studentCardUrl,
                          height: 240,
                          width: double.infinity,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) =>
                              secondary('Card image could not load.'),
                        ),
                      ),
                    ],
                  ],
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
        if (m.uid != null)
          StreamBuilder<Map<String, Map<String, dynamic>>>(
            stream: MemberDirectory.watchProfiles(),
            builder: (context, snap) {
              final doc = snap.data?[m.uid];
              final banned =
                  doc?['banned'] == true || doc?['accountStatus'] == 'banned';
              final role = (doc?['role'] as String?) ?? m.role;
              if (role == 'admin') {
                return TCard(
                  color: Pal.lilac,
                  child: secondary(
                    'Admin accounts cannot be banned from the app. Use Firebase Console for account-level action.',
                  ),
                );
              }
              return TButton(
                banned ? 'Unban user' : 'Ban user',
                outline: banned,
                icon: banned ? Icons.lock_open_outlined : Icons.block_outlined,
                onTap: () => setUserBanned(
                  context,
                  uid: m.uid!,
                  name: m.name,
                  banned: !banned,
                ),
              );
            },
          ),
      ],
    );
  }
}
