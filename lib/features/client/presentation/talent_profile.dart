import 'package:flutter/material.dart';
import '../../../core/parity.dart';
import '../../../core/structure.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/member_directory.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../product/presentation/product_screens.dart';

class TalentProfilePage extends StatelessWidget {
  const TalentProfilePage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    // Exact match only — never silently show a different person.
    final m = s.members.where((x) => x.id == s.activeMemberId).firstOrNull;
    if (m == null) {
      return TPage(
        title: 'Profile not found',
        subtitle: 'This profile may no longer be available.',
        tag: 'TALENT / PROFILE',
        children: [
          EmptyState(
            icon: Icons.person_search_outlined,
            title: 'Profile not found',
            message: 'Browse talent to find other students.',
            ctaLabel: 'Search talent',
            onCta: () => Nav.replace(context, 'talent_search'),
          ),
        ],
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => s.recordProfileView(m));
    return TPage(
      title: m.name,
      subtitle: m.skill,
      tag: 'TALENT / PROFILE',
      children: [
        FutureBuilder<Map<String, dynamic>?>(
          future: MemberDirectory.fetchProfile(m.uid),
          builder: (context, snap) {
            final doc = snap.data;
            final headline = (doc?['headline'] as String?)?.trim() ?? '';
            final university = (doc?['university'] as String?)?.trim() ?? '';
            final location = (doc?['location'] as String?)?.trim() ?? '';
            final semester = doc == null
                ? (m.semester > 0 ? m.semester : null)
                : (doc['semester'] as num?)?.toInt();
            final rate = (doc?['rate'] as num?)?.toInt() ?? m.rate;
            final meta = <String>[
              if (m.degree.trim().isNotEmpty) m.degree.trim(),
              if (semester != null && semester > 0) 'Semester $semester',
              if (m.cgpa != null) 'CGPA ${Cgpa.format(m.cgpa)}',
              if (m.affiliationLabel.isNotEmpty) m.affiliationLabel,
              if (headline.isNotEmpty)
                headline
              else if (m.skill.isNotEmpty)
                m.skill,
              if (university.isNotEmpty) university,
              if (m.company.isNotEmpty) m.company,
              if (m.businessType.isNotEmpty) m.businessType,
              if (m.city.isNotEmpty) m.city,
              if (location.isNotEmpty) location,
            ].join(' · ');
            return TCard(
              color: Pal.lilac,
              child: Column(
                children: [
                  avatar(m.name, radius: 44, photoUrl: m.photoUrl),
                  space,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          m.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (m.verified) ...[
                        const SizedBox(width: 7),
                        verifiedTick(size: 22),
                      ],
                    ],
                  ),
                  if (meta.isNotEmpty) secondary(meta),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    children: [
                      sellerLevelBadge(m.sellerLevel),
                      if (m.premium) premiumBadge(),
                      if (m.verified &&
                          StudentVerification.badgeLabel(
                                  m.verificationMethod, true)
                              .isNotEmpty)
                        tag(StudentVerification.badgeLabel(
                            m.verificationMethod, true)),
                    ],
                  ),
                  if (rate > 0) ...[space, tTitle('From PKR $rate', size: 20)],
                ],
              ),
            );
          },
        ),
        if (m.followers > 0 || m.profileViews > 0 || m.endorsements > 0)
          Row(
            children: [
              if (m.followers > 0)
                StatTile(
                  '${m.followers}',
                  'Followers',
                  icon: Icons.people_outline,
                ),
              if (m.followers > 0 && (m.profileViews > 0 || m.endorsements > 0))
                const SizedBox(width: 8),
              if (m.profileViews > 0)
                StatTile(
                  '${m.profileViews}',
                  'Profile views',
                  icon: Icons.visibility_outlined,
                ),
              if (m.profileViews > 0 && m.endorsements > 0)
                const SizedBox(width: 8),
              if (m.endorsements > 0)
                StatTile(
                  '${m.endorsements}',
                  'Endorsements',
                  icon: Icons.verified_outlined,
                ),
            ],
          ),
        TButton(
          m.followingByMe ? 'Following' : 'Follow',
          icon: m.followingByMe ? Icons.check_rounded : Icons.person_add_alt_1,
          onTap: () => s.toggleFollow(m),
        ),
        space,
        FutureBuilder<Map<String, dynamic>?>(
          future: MemberDirectory.fetchProfile(m.uid),
          builder: (context, snap) {
            final doc = snap.data;
            final about = (doc?['about'] as String?)?.trim() ?? m.about.trim();
            final skills = (doc?['skills'] as String?)?.trim() ?? '';
            // Real sections only: a section card appears only when
            // the user actually added entries.
            final sections = <(String, IconData, List<ProfileEntry>)>[
              (
                'Projects',
                Icons.folder_special_outlined,
                doc == null
                    ? m.projects
                    : profileEntriesFrom(doc['projects'])
              ),
              (
                'Internships',
                Icons.work_history_outlined,
                doc == null
                    ? m.internships
                    : profileEntriesFrom(doc['internships'])
              ),
              (
                'Education',
                Icons.school_outlined,
                doc == null
                    ? m.education
                    : profileEntriesFrom(doc['education'])
              ),
              (
                'Certificates',
                Icons.workspace_premium_outlined,
                doc == null
                    ? m.certificates
                    : profileEntriesFrom(doc['certificates'])
              ),
              (
                'Achievements',
                Icons.emoji_events_outlined,
                doc == null
                    ? m.achievements
                    : profileEntriesFrom(doc['achievements'])
              ),
            ].where((section) => section.$3.isNotEmpty).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      tTitle('About ${m.name.split(' ').first}'),
                      space,
                      secondary(
                        about.isNotEmpty
                            ? about
                            : '${m.name.split(' ').first} has not added an about section yet.',
                      ),
                      if (skills.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        tTitle('Skills', size: 17),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            for (final skill
                                in skills
                                    .split(',')
                                    .map((e) => e.trim())
                                    .where((e) => e.isNotEmpty))
                              tag(skill),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                for (final (title, icon, entries) in sections)
                  TCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        tTitle(title, size: 19),
                        const SizedBox(height: 8),
                        for (final e in entries)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(icon, color: Pal.tealDeep),
                            title: Text(e.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            subtitle:
                                e.subtitle.isEmpty ? null : Text(e.subtitle),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        if (m.role == 'client') ...[
          TButton(
            'Open company page',
            icon: Icons.business_outlined,
            onTap: () {
              s.activeMemberId = m.id;
              Nav.go(context, 'company_page');
            },
          ),
          space,
        ],
        if (m.companyId.isNotEmpty) ...[
          TButton(
            'View ${m.companyName}',
            outline: true,
            icon: Icons.business_outlined,
            onTap: () {
              final company = s.members
                  .where((x) => x.uid == m.companyId)
                  .firstOrNull;
              if (company != null) {
                s.activeMemberId = company.id;
                Nav.go(context, 'company_page');
              } else {
                Nav.go(context, 'companies');
              }
            },
          ),
          space,
        ],
        TButton(
          m.shortlisted ? 'Remove from shortlist' : 'Add to shortlist',
          icon: Icons.bookmark_outline,
          onTap: () => s.toggleShortlist(m),
        ),
        space,
        TButton(
          m.connected ? 'Disconnect' : 'Connect',
          outline: true,
          icon: Icons.person_add_alt_1,
          onTap: () => s.toggleConnection(m),
        ),
        space,
        TButton(
          'Message',
          icon: Icons.chat_bubble_outline,
          onTap: () async {
            final opened = await TalaashScope.messages(
              context,
            ).startChatWith(m);
            if (!context.mounted) return;
            if (opened) {
              Nav.go(context, 'chat_conversation');
            } else {
              toast(
                context,
                'Could not start the conversation. Check your connection and try again.',
              );
            }
          },
        ),
      ],
    );
  }
}
