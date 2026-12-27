import 'package:flutter/material.dart';

import '../../calls/presentation/call_buttons.dart';

import '../../../core/parity.dart';
import '../../../core/router.dart';
import '../../../core/structure.dart';
import '../../../core/theme.dart';
import '../../../data/retention_repository.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../product/presentation/product_screens.dart';
import '../../retention/presentation/retention_cards.dart';
import '../../student/domain/linkedin_profile.dart';
import '../../student/presentation/profile_widgets.dart';

/// LinkedIn-style public profile: cover banner, overlapping photo,
/// name + tick, headline, city + contact info (owner's privacy
/// choice enforced), followers, university/company, Open-to-work
/// card when on, then About / Services / Activity / Experience /
/// Education / Licenses & certifications / Projects / Skills /
/// Interests. The "..." menu carries Message, Save as PDF,
/// Copy link, Report and Block.
class TalentProfilePage extends StatelessWidget {
  const TalentProfilePage({super.key});

  Future<void> _message(BuildContext context, TalaashStore s, TMember m) async {
    final opened = await TalaashScope.messages(context).startChatWith(m);
    if (!context.mounted) return;
    if (opened) {
      Nav.go(context, 'chat_conversation');
    } else {
      toast(
        context,
        'Could not start the conversation. Check your connection and try again.',
      );
    }
  }

  Future<void> _report(BuildContext context, TalaashStore s, TMember m) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Report ${m.name}'),
        children: [
          for (final option in const [
            'Spam or scam',
            'Fake profile',
            'Harassment',
            'Inappropriate content',
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, option),
              child: Text(option),
            ),
        ],
      ),
    );
    if (reason == null || !context.mounted) return;
    s.fileReport(
      'Profile report: ${m.name} — $reason',
      targetType: 'user',
      targetId: m.uid ?? '',
    );
    toast(context, 'Report sent. Our team will review this profile.');
  }

  Widget _moreMenu(BuildContext context, TalaashStore s, TMember m) {
    final publicUrl = publicProfileUrl(username: m.username, uid: m.uid);
    return PopupMenuButton<String>(
      tooltip: 'More actions',
      icon: const Icon(Icons.more_horiz_rounded),
      onSelected: (value) async {
        switch (value) {
          case 'message':
            await _message(context, s, m);
          case 'pdf':
            await saveProfilePdf(
              context,
              name: m.name,
              cvText: profileCvText(
                name: m.name,
                headline: m.headline,
                location: m.city,
                publicUrl: publicUrl,
                about: m.about,
                university: m.university,
                degree: m.degree,
                skills: m.skillsText,
                services: m.services,
                experience: [...m.experience, ...m.internships],
                education: m.education,
                certificates: m.certificates,
                projects: m.projects,
                interests: m.interests,
              ),
            );
          case 'copy':
            await copyProfileLink(context, publicUrl);
          case 'report':
            await _report(context, s, m);
          case 'block':
            s.toggleBlocked(m);
            if (context.mounted) {
              toast(
                context,
                m.blocked
                    ? '${m.name} blocked. They cannot message you.'
                    : '${m.name} unblocked.',
              );
            }
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: 'message',
          child: ListTile(
            leading: Icon(Icons.chat_bubble_outline_rounded),
            title: Text('Message'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        const PopupMenuItem(
          value: 'pdf',
          child: ListTile(
            leading: Icon(Icons.picture_as_pdf_outlined),
            title: Text('Save profile as PDF'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        const PopupMenuItem(
          value: 'copy',
          child: ListTile(
            leading: Icon(Icons.link_rounded),
            title: Text('Copy profile link'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        const PopupMenuItem(
          value: 'report',
          child: ListTile(
            leading: Icon(Icons.flag_outlined),
            title: Text('Report profile'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: 'block',
          child: ListTile(
            leading: const Icon(Icons.block_outlined),
            title: Text(m.blocked ? 'Unblock' : 'Block'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      s.recordProfileView(m);
      // Real "who viewed" record (1/viewer/day, rules-enforced).
      if (s.uid != null && m.uid != null) {
        RetentionRepository().recordWhoViewed(
          viewerId: s.uid!,
          viewerName: s.name,
          viewerPhoto: s.photoUrl.isEmpty ? null : s.photoUrl,
          targetId: m.uid!,
        );
      }
    });

    final publicUrl = publicProfileUrl(username: m.username, uid: m.uid);
    final privacy = ContactPrivacy.fromValue(m.contactPrivacy);
    if (m.email.isEmpty && m.phone.isEmpty) {
      // Private contact docs; rules enforce the owner's privacy.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => s.loadMemberContact(m),
      );
    }
    final contactVisible = canSeeContact(
      privacy,
      viewerIsOwner: false,
      viewerIsConnection: m.connected,
    );
    final cityLine = [
      if (m.city.trim().isNotEmpty) m.city.trim(),
      if (m.location.trim().isNotEmpty && m.location.trim() != m.city.trim())
        m.location.trim(),
    ].join(' · ');
    final headline = m.headline.trim().isNotEmpty ? m.headline.trim() : m.skill;
    final skillList = m.skillsText
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return TPage(
      title: m.name,
      tag: 'TALENT / PROFILE',
      hero: false,
      actions: [CallButtons(otherUid: m.uid)],
      children: [
        // ── Header ────────────────────────────────────────────────────
        TCard(
          padding: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProfileCover(coverUrl: m.coverUrl),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Transform.translate(
                      offset: const Offset(0, -42),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: context.surfaceColor,
                            width: 4,
                          ),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => showPhotoViewer(
                            context,
                            name: m.name,
                            photoUrl: m.photoUrl ?? '',
                          ),
                          child: avatar(
                            m.name,
                            radius: 46,
                            photoUrl: m.photoUrl,
                          ),
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(0, -30),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  m.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 27,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -.7,
                                  ),
                                ),
                              ),
                              if (m.verified) ...[
                                const SizedBox(width: 7),
                                verifiedTick(size: 24),
                              ],
                              if (m.premium) ...[
                                const SizedBox(width: 8),
                                premiumBadge(),
                              ],
                              const Spacer(),
                              _moreMenu(context, s, m),
                            ],
                          ),
                          if (headline.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              headline,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 5),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (cityLine.isNotEmpty)
                                Text(
                                  cityLine,
                                  style: TextStyle(
                                    color: context.mutedColor,
                                    fontSize: 13.5,
                                  ),
                                ),
                              if (cityLine.isNotEmpty)
                                Text(
                                  ' · ',
                                  style: TextStyle(color: context.mutedColor),
                                ),
                              InkWell(
                                onTap: () => showContactInfo(
                                  context,
                                  name: m.name,
                                  publicUrl: publicUrl,
                                  city: cityLine,
                                  email: contactVisible ? m.email : null,
                                  phone: contactVisible && m.showPhone
                                      ? m.phone
                                      : null,
                                  restricted: !contactVisible,
                                ),
                                child: const Text(
                                  'Contact info',
                                  style: TextStyle(
                                    color: Pal.tealDeep,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Icon(
                                m.affiliationLabel.isNotEmpty ||
                                        m.company.isNotEmpty
                                    ? Icons.business_outlined
                                    : Icons.school_outlined,
                                size: 16,
                                color: context.mutedColor,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  [
                                    if (m.affiliationLabel.isNotEmpty)
                                      m.affiliationLabel,
                                    if (m.company.isNotEmpty) m.company,
                                    if (m.university.isNotEmpty) m.university,
                                    if (m.degree.trim().isNotEmpty)
                                      m.degree.trim(),
                                    if (m.semester > 0)
                                      'Semester ${m.semester}',
                                    if (m.cgpa != null)
                                      'CGPA ${Cgpa.format(m.cgpa)}',
                                  ].join(' · '),
                                  style: TextStyle(
                                    color: context.mutedColor,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 14,
                            children: [
                              Text(
                                '${m.followers} followers',
                                style: const TextStyle(
                                  color: Pal.tealDeep,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                '${m.following} following',
                                style: TextStyle(
                                  color: context.mutedColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              if (m.endorsements > 0)
                                Text(
                                  '${m.endorsements} endorsements',
                                  style: TextStyle(
                                    color: context.mutedColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              sellerLevelBadge(m.sellerLevel),
                              if (m.verified &&
                                  StudentVerification.badgeLabel(
                                    m.verificationMethod,
                                    true,
                                  ).isNotEmpty)
                                tag(
                                  StudentVerification.badgeLabel(
                                    m.verificationMethod,
                                    true,
                                  ),
                                ),
                              if (m.rate > 0) tag('From PKR ${m.rate}'),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Wrap(
                            spacing: 9,
                            runSpacing: 9,
                            children: [
                              FilledButton.icon(
                                onPressed: () => s.toggleConnection(m),
                                icon: Icon(
                                  m.connected
                                      ? Icons.check_rounded
                                      : Icons.person_add_alt_1,
                                  size: 18,
                                ),
                                label: Text(switch (m.connectionState) {
                                  'connected' => 'Connected',
                                  'pending_sent' => 'Pending',
                                  'pending_received' => 'Accept',
                                  _ => 'Connect',
                                }),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _message(context, s, m),
                                icon: const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  size: 17,
                                ),
                                label: const Text('Message'),
                              ),
                              CallButtons(otherUid: m.uid),
                              OutlinedButton(
                                onPressed: () => s.toggleFollow(m),
                                child: Text(
                                  m.followingByMe ? 'Following' : 'Follow',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        OpenToCard(
          enabled: m.openToWork,
          options: m.openTo,
          note: m.openToNote,
        ),
        FeaturedCard(entries: m.featured),

        // ── About ─────────────────────────────────────────────────────
        AboutCard(about: m.about),

        // ── Services / Activity / Experience / Education / Licenses ──
        ProfileEntriesCard(
          title: 'Services',
          icon: Icons.design_services_outlined,
          entries: m.services,
        ),
        ActivityCard(member: m),
        ProfileEntriesCard(
          title: 'Experience',
          icon: Icons.work_history_outlined,
          entries: [...m.experience, ...m.internships],
        ),
        ProfileEntriesCard(
          title: 'Education',
          icon: Icons.school_outlined,
          entries: m.education,
        ),
        ProfileEntriesCard(
          title: 'Licenses & certifications',
          icon: Icons.workspace_premium_outlined,
          entries: m.certificates,
        ),
        ProfileEntriesCard(
          title: 'Projects',
          icon: Icons.folder_special_outlined,
          entries: m.projects,
        ),
        ProfileEntriesCard(
          title: 'Achievements',
          icon: Icons.emoji_events_outlined,
          entries: m.achievements,
        ),

        // ── Skills ────────────────────────────────────────────────────
        if (skillList.isNotEmpty)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                sectionHeader('Skills'),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [for (final skill in skillList) tag(skill)],
                ),
              ],
            ),
          ),

        // ── Interests ─────────────────────────────────────────────────
        if (m.interests.isNotEmpty)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                sectionHeader('Interests'),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [for (final interest in m.interests) tag(interest)],
                ),
              ],
            ),
          ),

        PeopleAlsoViewedCard(
          people:
              (s.members
                      .where(
                        (x) => x.uid != m.uid && x.uid != s.uid && !x.blocked,
                      )
                      .toList()
                    ..sort((a, b) {
                      int score(TMember x) =>
                          (x.university.isNotEmpty &&
                                  x.university == m.university
                              ? 2
                              : 0) +
                          x.skill
                              .split(',')
                              .where(
                                (k) => m.skill.toLowerCase().contains(
                                  k.trim().toLowerCase(),
                                ),
                              )
                              .length;
                      return score(b).compareTo(score(a));
                    }))
                  .take(5)
                  .toList(),
        ),
        EndorseSkillButton(member: m),
        space,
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
          outline: true,
          icon: Icons.bookmark_outline,
          onTap: () => s.toggleShortlist(m),
        ),
      ],
    );
  }
}
