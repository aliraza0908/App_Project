import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/parity.dart';
import '../../../core/structure.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/member_directory.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../product/presentation/product_screens.dart';

/// LinkedIn-style profile: cover banner, overlapping photo, name +
/// tick + headline, counts, then About / Skills / Gigs / Portfolio /
/// Reviews / Activity — one clean card per section, same order for
/// every user.
class MyProfilePage extends StatelessWidget {
  const MyProfilePage({super.key});

  Future<void> _requestVerification(BuildContext context) async {
    final store = TalaashScope.of(context);
    final institute = TextEditingController(text: store.university);
    final degree = TextEditingController(text: store.degree);
    final roll = TextEditingController(text: store.rollNumber);
    var semester = store.semester.clamp(1, 12);
    Uint8List? cardBytes;
    String? cardName;
    String? error;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Student card verification'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Student card ki tasveer lagayein, verification ke baad account active ho jayega.',
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: institute,
                  maxLength: Limits.institute,
                  decoration: const InputDecoration(labelText: 'Institute'),
                ),
                TextField(
                  controller: degree,
                  maxLength: Limits.degree,
                  decoration: const InputDecoration(labelText: 'Degree'),
                ),
                DropdownButtonFormField<int>(
                  initialValue: semester,
                  decoration: const InputDecoration(labelText: 'Semester'),
                  items: [
                    for (var i = 1; i <= 12; i++)
                      DropdownMenuItem(value: i, child: Text('Semester $i')),
                  ],
                  onChanged: (v) => setState(() => semester = v ?? semester),
                ),
                TextField(
                  controller: roll,
                  maxLength: Limits.rollNumber,
                  decoration: const InputDecoration(
                    labelText: 'Roll number',
                    hintText: 'FA24-BSE-105',
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final file = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 1600,
                      imageQuality: 85,
                    );
                    if (file == null) return;
                    final bytes = await file.readAsBytes();
                    setState(() {
                      cardBytes = bytes;
                      cardName = file.name;
                      error = null;
                    });
                  },
                  icon: const Icon(Icons.badge_outlined),
                  label: Text(
                    cardName == null
                        ? 'Student card ki tasveer lagayein'
                        : 'Card selected: $cardName',
                  ),
                ),
                if (cardBytes != null) ...[
                  const SizedBox(height: 10),
                  Image.memory(cardBytes!, height: 150, fit: BoxFit.contain),
                ],
                if (error != null) ...[
                  const SizedBox(height: 10),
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
              onPressed: () {
                if (institute.text.trim().isEmpty ||
                    degree.text.trim().isEmpty) {
                  setState(() => error = 'Institute aur degree likhein.');
                  return;
                }
                final rollError = StudentVerification.rollNumber(roll.text);
                if (rollError != null) {
                  setState(() => error = rollError);
                  return;
                }
                if (cardBytes == null) {
                  setState(() => error = 'Student card ki tasveer lagayein.');
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted || cardBytes == null) return;
    try {
      // Private Storage upload (owner + admin read only); only the
      // object path is stored, never a public URL.
      await store.submitStudentCardVerification(
        cardBytes: cardBytes!,
        cardFilename: cardName ?? 'student-card.jpg',
        institute: institute.text.trim(),
        degreeValue: degree.text.trim(),
        semesterValue: semester,
        roll: roll.text.trim(),
      );
      if (context.mounted) {
        toast(context, 'Verification request sent to admin');
      }
    } catch (_) {
      if (context.mounted) {
        toast(
          context,
          'Could not send the request. Check your connection and try again.',
        );
      }
    }
  }

  Widget _section(
    String title,
    List<Widget> children, {
    String? action,
    VoidCallback? onAction,
  }) => TCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [sectionHeader(title, action, onAction), ...children],
    ),
  );

  /// One LinkedIn-style section (education / certificates /
  /// achievements): real entries only, honest empty state otherwise.
  Widget _entriesSection(
    BuildContext context,
    String title,
    IconData icon,
    List<ProfileEntry> entries,
    String emptyText,
  ) {
    return _section(
      title,
      [
        if (entries.isEmpty)
          secondary(emptyText)
        else
          for (final e in entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(icon, color: Pal.tealDeep),
              title: Text(
                e.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: e.subtitle.isEmpty ? null : Text(e.subtitle),
            ),
      ],
      action: 'Edit',
      onAction: () => Nav.go(context, 'edit_profile'),
    );
  }

  Widget _count(BuildContext context, String value, String label) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w900,
            letterSpacing: -.4,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: context.mutedColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final skillList = s.skills
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final fallbackHeadline = skillList.isEmpty
        ? 'Student · Semester ${s.semester}'
        : skillList.take(3).join(' · ');
    final myGigs = s.gigs
        .where((g) => s.myGigs.contains(g) || g.owner == s.name)
        .toList();
    final myPosts = s.posts.where(s.isOwnPost).take(2).toList();
    final connections = s.members.where((m) => m.connected).length;
    // Counts live in their own small stats row below, never in the
    // header, and a zero count is simply not shown.
    final stats = <(int, String)>[
      if (connections > 0) (connections, 'Connections'),
      if (s.myFollowers > 0) (s.myFollowers, 'Followers'),
      if (s.myFollowing > 0) (s.myFollowing, 'Following'),
      if (s.myProfileViews > 0) (s.myProfileViews, 'Profile views'),
      if (s.myCompletedOrders > 0) (s.myCompletedOrders, 'Completed orders'),
      if (s.myEndorsements > 0) (s.myEndorsements, 'Endorsed skills'),
    ];

    return TPage(
      title: 'My profile',
      tag: 'STUDENT / PROFILE',
      hero: false,
      children: [
        // ── Header: cover + overlapping photo + identity ──────────────
        TCard(
          padding: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 132,
                decoration: const BoxDecoration(
                  gradient: Pal.heroGradient,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -30,
                      top: -52,
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Pal.tealBright.withValues(alpha: .35),
                            width: 18,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 30,
                      bottom: 18,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: const BoxDecoration(
                          gradient: Pal.goldGradient,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const Positioned(
                      left: 22,
                      top: 20,
                      child: Text(
                        'TALAASH',
                        style: TextStyle(
                          color: Pal.tealBright,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
                        child: avatar(
                          s.name,
                          radius: 46,
                          photoUrl: s.photoUrl.isEmpty ? null : s.photoUrl,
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
                                  s.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 27,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -.7,
                                  ),
                                ),
                              ),
                              if (s.myVerified) ...[
                                const SizedBox(width: 7),
                                verifiedTick(size: 24),
                              ],
                              if (s.isPremium) ...[
                                const SizedBox(width: 8),
                                premiumBadge(),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          FutureBuilder<Map<String, dynamic>?>(
                            future: MemberDirectory.fetchProfile(s.uid),
                            builder: (context, snap) {
                              final doc = snap.data;
                              final realHeadline =
                                  (doc?['headline'] as String?)?.trim() ?? '';
                              final university =
                                  (doc?['university'] as String?)?.trim() ?? '';
                              final location =
                                  (doc?['location'] as String?)?.trim() ?? '';
                              final place = [
                                university,
                                location,
                              ].where((x) => x.isNotEmpty).join(' · ');
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    realHeadline.isNotEmpty
                                        ? realHeadline
                                        : fallbackHeadline,
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (place.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      place,
                                      style: TextStyle(
                                        color: context.mutedColor,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Icon(
                                Icons.school_outlined,
                                size: 16,
                                color: context.mutedColor,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                [
                                  if (s.degree.trim().isNotEmpty)
                                    s.degree.trim(),
                                  'Semester ${s.semester}',
                                  if (s.cgpa != null)
                                    'CGPA ${Cgpa.format(s.cgpa)}',
                                  'Student',
                                ].join(' · '),
                                style: TextStyle(
                                  color: context.mutedColor,
                                  fontSize: 13.5,
                                ),
                              ),
                              if (s.myRatingCount > 0) ...[
                                const SizedBox(width: 12),
                                ratingStars(s.myRatingAverage, size: 15),
                                const SizedBox(width: 5),
                                Text(
                                  '${s.myRatingAverage.toStringAsFixed(1)} (${s.myRatingCount})',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 18),
                          TButton(
                            'Edit profile',
                            icon: Icons.edit_outlined,
                            onTap: () => Nav.go(context, 'edit_profile'),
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

        ProfileCompletenessCard(
          percent: s.profileCompleteness,
          missingSteps: s.profileMissingSteps,
          onTap: () => Nav.go(context, 'edit_profile'),
        ),

        // ── About ─────────────────────────────────────────────────────
        _section('About', [
          secondary(
            s.about.isEmpty
                ? 'Tell clients who you are, what you build and what you are looking for. Tap Edit profile to add your story.'
                : s.about,
          ),
        ]),

        // ── Skills ────────────────────────────────────────────────────
        _section('Skills', [
          if (skillList.isEmpty)
            secondary(
              'No skills added yet. Add your skills so clients and smart matching can find you.',
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final skill in skillList) tag(skill)],
            ),
          if (s.myApprovedEndorsements.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Endorsed by teachers',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final e in s.myApprovedEndorsements)
                  endorsedSkillChip(e.skill, e.endorserName),
              ],
            ),
          ],
          const SizedBox(height: 14),
          TButton(
            'Skill endorsements',
            outline: true,
            icon: Icons.school_outlined,
            onTap: () => Nav.go(context, 'endorsements'),
          ),
        ]),

        if (s.affiliationLabel.isNotEmpty)
          _section('Company', [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.business_outlined,
                color: Pal.tealDeep,
              ),
              title: Text(
                s.affiliationLabel,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('Tap to open the company page'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                final company = s.members
                    .where((m) => m.uid == s.companyId)
                    .firstOrNull;
                if (company != null) {
                  s.activeMemberId = company.id;
                  Nav.go(context, 'company_page');
                } else {
                  Nav.go(context, 'companies');
                }
              },
            ),
          ]),
        _entriesSection(
          context,
          'Projects',
          Icons.folder_special_outlined,
          s.profileProjects,
          'Add your projects — they are part of your profile CV when you apply.',
        ),
        _entriesSection(
          context,
          'Internships',
          Icons.work_history_outlined,
          s.internships,
          'No internships yet. Add roles you have done, with the company name.',
        ),

        // ── Education / Certificates / Achievements ───────────────────
        _entriesSection(
          context,
          'Education',
          Icons.school_outlined,
          s.education,
          'Add your degree and university so clients know your background. Tap Edit to add it.',
        ),
        _entriesSection(
          context,
          'Certificates',
          Icons.workspace_premium_outlined,
          s.certificates,
          'No certificates yet. Add courses or certifications you have completed.',
        ),
        _entriesSection(
          context,
          'Achievements',
          Icons.emoji_events_outlined,
          s.achievements,
          'No achievements yet. Add hackathon wins, awards or society roles.',
        ),

        // ── Gigs ──────────────────────────────────────────────────────
        _section(
          'Gigs',
          [
            if (myGigs.isEmpty)
              secondary(
                'You have not published a gig yet. Create one and clients can hire you with escrow protection.',
              )
            else
              for (final g in myGigs.take(3))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: Pal.oliveGradient,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(Icons.work_outline, color: Pal.plumDeep),
                  ),
                  title: Text(
                    g.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    [
                      g.category,
                      if (g.views > 0) '${g.views} views',
                      if (g.applicationsCount > 0)
                        '${g.applicationsCount} applications',
                    ].join(' · '),
                  ),
                  trailing: Text(
                    'PKR ${g.price}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: Pal.tealDeep,
                    ),
                  ),
                  onTap: () {
                    s.activeGigId = g.id;
                    Nav.go(context, 'gig_details');
                  },
                ),
          ],
          action: 'My gigs',
          onAction: () => Nav.go(context, 'my_gigs'),
        ),

        // ── Portfolio ─────────────────────────────────────────────────
        _section(
          'Portfolio',
          [
            if (s.portfolio.isEmpty)
              secondary(
                'Show your best work here. Projects you add appear on your public profile.',
              )
            else
              for (final item in s.portfolio.take(3))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.folder_special_outlined,
                    color: Pal.tealDeep,
                  ),
                  title: Text(
                    item,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    s.portfolioDetails[item] ?? 'Portfolio project',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Nav.go(context, 'portfolio'),
                ),
          ],
          action: 'See all',
          onAction: () => Nav.go(context, 'portfolio'),
        ),

        // ── Reviews ───────────────────────────────────────────────────
        _section('Reviews', [
          if (s.myRatingCount == 0)
            secondary(
              'No reviews yet. Complete your first order and client reviews will appear here.',
            )
          else ...[
            Row(
              children: [
                Text(
                  s.myRatingAverage.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ratingStars(s.myRatingAverage),
                    const SizedBox(height: 3),
                    secondary('${s.myRatingCount} client reviews'),
                  ],
                ),
              ],
            ),
            for (final r
                in s.reviews.where((r) => r.revieweeId == s.uid).take(3)) ...[
              const Divider(height: 26),
              Row(
                children: [
                  avatar(
                    r.reviewerName.isEmpty ? 'Client' : r.reviewerName,
                    radius: 16,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      r.reviewerName.isEmpty ? 'Client' : r.reviewerName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  ratingStars(r.rating.toDouble(), size: 14),
                ],
              ),
              if (r.text.isNotEmpty) ...[
                const SizedBox(height: 7),
                secondary(r.text),
              ],
            ],
          ],
        ]),

        // ── Stats (only counts above zero; hidden entirely when all zero) ──
        if (stats.isNotEmpty)
          _section('Your activity at a glance', [
            Row(
              children: [
                for (final (value, label) in stats)
                  _count(context, '$value', label),
              ],
            ),
            const SizedBox(height: 14),
            TButton(
              'Gig analytics',
              outline: true,
              icon: Icons.auto_graph_outlined,
              onTap: () => Nav.go(context, 'gig_analytics'),
            ),
          ]),

        // ── Activity ──────────────────────────────────────────────────
        sectionHeader(
          'Activity',
          'See feed',
          () => Nav.go(context, 'explore_feed'),
        ),
        if (myPosts.isEmpty)
          TCard(
            child: secondary(
              'Your posts will appear here. Share an update with your network from the home feed.',
            ),
          )
        else
          for (final p in myPosts) postTile(context, p),

        // ── Verification + Premium ────────────────────────────────────
        _section('Verification', [
          Row(
            children: [
              const Icon(Icons.verified_outlined, color: Pal.tealDeep),
              const SizedBox(width: 9),
              Expanded(
                child: secondary(
                  s.myVerified
                      ? '${s.myBadgeLabel.isEmpty ? 'Your profile is verified.' : s.myBadgeLabel}. The blue tick shows next to your name across Talaash.'
                      : s.myVerificationStatus == 'pending'
                      ? 'Your verification request is with the admin. The tick appears here once approved.'
                      : s.myVerificationStatus == 'rejected'
                      ? 'Your last verification request was not approved. Check your details and submit again.'
                      : 'Student card ki tasveer lagayein, verification ke baad account active ho jayega.',
                ),
              ),
            ],
          ),
          if (!s.myVerified && s.myVerificationStatus == 'rejected')
            FutureBuilder<Map<String, dynamic>?>(
              future: MemberDirectory.fetchProfile(s.uid),
              builder: (context, snap) {
                final reason =
                    (snap.data?['verificationRejectionReason'] as String?)
                        ?.trim() ??
                    '';
                if (reason.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: secondary('Admin note: $reason'),
                );
              },
            ),
          if (!s.myVerified && s.myVerificationStatus != 'pending') ...[
            const SizedBox(height: 14),
            TButton(
              s.myVerificationStatus == 'rejected'
                  ? 'Request verification again'
                  : 'Request verification',
              icon: Icons.badge_outlined,
              onTap: () => _requestVerification(context),
            ),
          ],
          if (!s.myVerified &&
              (s.studentCardPath.isNotEmpty ||
                  s.studentCardUrl.isNotEmpty)) ...[
            const SizedBox(height: 10),
            TButton(
              'Withdraw student card',
              outline: true,
              icon: Icons.delete_outline_rounded,
              onTap: () async {
                try {
                  await s.withdrawVerification();
                  if (context.mounted) {
                    toast(context, 'Student card withdrawn and deleted');
                  }
                } catch (_) {
                  if (context.mounted) {
                    toast(
                      context,
                      'Could not withdraw the card. Please try again.',
                    );
                  }
                }
              },
            ),
          ],
        ]),
        TCard(
          color: Pal.lilac,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.workspace_premium_outlined, color: Pal.gold),
                  const SizedBox(width: 9),
                  Expanded(child: tTitle('Talaash Premium', size: 19)),
                  tag(s.isPremium ? 'ACTIVE' : 'PLANS'),
                ],
              ),
              const SizedBox(height: 9),
              secondary(
                s.isPremium
                    ? 'Premium is active on your account.'
                    : 'Premium badge on your profile, gigs and talent search. Pay by JazzCash/Easypaisa; an admin verifies your TID before activation.',
              ),
              const SizedBox(height: 14),
              TButton(
                s.isPremium ? 'View Premium' : 'See Premium plans',
                icon: Icons.workspace_premium_outlined,
                onTap: () => Nav.go(context, 'premium_plans'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
