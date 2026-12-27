import '../../../shared/pick_photo.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/parity.dart';
import '../../../core/structure.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/member_directory.dart';
import '../../../data/roll_claims.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/university_field.dart';
import '../../cv/presentation/cv_button.dart';
import '../../product/presentation/product_screens.dart';
import '../domain/linkedin_profile.dart';
import 'profile_widgets.dart';

/// LinkedIn-style profile: uploadable cover banner (branded
/// gradient by default), overlapping photo, name + tick, headline,
/// city + contact info, connections/followers, university/company,
/// Open to / Add section / Edit / More, Open-to-work card,
/// Suggested prompts, private dashboard, then About / Services /
/// Activity / Experience / Education / Licenses & certifications /
/// Projects / Skills / Interests — one clean card per section.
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
                  'Upload a photo of your student card. Your account will be activated after verification.',
                ),
                const SizedBox(height: 14),
                PakistanUniversityField(
                  controller: institute,
                  label: 'Institute',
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
                    final file = await pickPhoto(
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
                        ? 'Upload a photo of your student card'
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
                  setState(() => error = 'Please enter your institute and degree.');
                  return;
                }
                final rollError = StudentVerification.rollNumber(roll.text);
                if (rollError != null) {
                  setState(() => error = rollError);
                  return;
                }
                if (cardBytes == null) {
                  setState(() => error = 'Please upload a photo of your student card.');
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
    } on RollClaimTakenException catch (e) {
      if (context.mounted) toast(context, e.message);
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

  String _cvText(TalaashStore s) => profileCvText(
    name: s.name,
    headline: s.headline,
    location: [
      s.city,
      s.location,
    ].where((x) => x.trim().isNotEmpty).join(' · '),
    publicUrl: s.publicProfileLink,
    about: s.about,
    university: s.university,
    degree: s.degree,
    skills: s.skills,
    services: s.services,
    experience: [...s.experience, ...s.internships],
    education: s.education,
    certificates: s.certificates,
    projects: s.profileProjects,
    interests: s.interests,
  );

  /// "..." More menu (own profile): share, save PDF CV, copy link.
  /// Message / report / block live on other people's profiles.
  Widget _moreMenu(BuildContext context, TalaashStore s) {
    return PopupMenuButton<String>(
      tooltip: 'More actions',
      icon: const Icon(Icons.more_horiz_rounded),
      onSelected: (value) async {
        switch (value) {
          case 'share':
            await shareProfileSheet(context, s.publicProfileLink, name: s.name);
          case 'copy':
            await copyProfileLink(context, s.publicProfileLink);
          case 'pdf':
            await saveProfilePdf(context, name: s.name, cvText: _cvText(s));
          case 'edit':
            Nav.go(context, 'edit_profile');
          case 'settings':
            Nav.go(context, 'settings');
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem(
          value: 'share',
          child: ListTile(
            leading: Icon(Icons.share_outlined),
            title: Text('Share profile'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: 'pdf',
          child: ListTile(
            leading: Icon(Icons.picture_as_pdf_outlined),
            title: Text('Save profile as PDF'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: 'copy',
          child: ListTile(
            leading: Icon(Icons.link_rounded),
            title: Text('Copy profile link'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: 'edit',
          child: ListTile(
            leading: Icon(Icons.edit_outlined),
            title: Text('Edit profile'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: 'settings',
          child: ListTile(
            leading: Icon(Icons.settings_outlined),
            title: Text('Settings & privacy'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }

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
    final cityLine = [
      if (s.city.trim().isNotEmpty) s.city.trim(),
      if (s.location.trim().isNotEmpty && s.location.trim() != s.city.trim())
        s.location.trim(),
    ].join(' · ');
    final followingPeople = s.members
        .where((m) => m.followingByMe && !m.blocked)
        .toList();
    final prompts = suggestedPrompts(
      hasPhoto: s.photoUrl.isNotEmpty,
      hasCover: s.coverUrl.isNotEmpty,
      hasHeadline: s.headline.trim().isNotEmpty,
      hasAbout: s.about.trim().length >= 20,
      hasUsername: s.username.isNotEmpty,
      openToWork: s.openToWork,
      hasServices: s.services.isNotEmpty,
      hasExperience: s.experience.isNotEmpty || s.internships.isNotEmpty,
    );

    final sections = <Widget>[
        const CvButton(),
        // ── Header: cover + overlapping photo + identity ──────────────
        TCard(
          padding: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProfileCover(coverUrl: s.coverUrl, editable: true),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Transform.translate(
                      offset: const Offset(0, -42),
                      child: Stack(
                        children: [
                          Container(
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
                                name: s.name,
                                photoUrl: s.photoUrl,
                                editable: true,
                              ),
                              child: avatar(
                                s.name,
                                radius: 46,
                                photoUrl: s.photoUrl.isEmpty
                                    ? null
                                    : s.photoUrl,
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Material(
                              color: Pal.tealDeep,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => Nav.go(context, 'edit_profile'),
                                child: const Padding(
                                  padding: EdgeInsets.all(6),
                                  child: Icon(
                                    Icons.camera_alt_outlined,
                                    color: Colors.white,
                                    size: 15,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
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
                              const Spacer(),
                              IconButton(
                                tooltip: 'Share profile',
                                onPressed: () => shareProfileSheet(
                                  context,
                                  s.publicProfileLink,
                                  name: s.name,
                                ),
                                icon: const Icon(
                                  Icons.share_outlined,
                                  size: 20,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit intro',
                                onPressed: () => showEditIntroSheet(context),
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 20,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Settings',
                                onPressed: () => Nav.go(context, 'settings'),
                                icon: const Icon(
                                  Icons.settings_outlined,
                                  size: 20,
                                ),
                              ),
                              _moreMenu(context, s),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.headline.trim().isNotEmpty
                                ? s.headline.trim()
                                : fallbackHeadline,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5),
                          // City · Contact info (privacy-aware dialog)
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
                                  name: s.name,
                                  publicUrl: s.publicProfileLink,
                                  city: cityLine,
                                  email: s.email,
                                  phone: s.showPhone ? s.phone : null,
                                  restricted: false,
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
                          // University / company
                          Row(
                            children: [
                              Icon(
                                s.affiliationLabel.isNotEmpty
                                    ? Icons.business_outlined
                                    : Icons.school_outlined,
                                size: 16,
                                color: context.mutedColor,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  [
                                    if (s.affiliationLabel.isNotEmpty)
                                      s.affiliationLabel,
                                    if (s.university.trim().isNotEmpty)
                                      s.university.trim(),
                                    if (s.degree.trim().isNotEmpty)
                                      s.degree.trim(),
                                    'Semester ${s.semester}',
                                    if (s.cgpa != null)
                                      'CGPA ${Cgpa.format(s.cgpa)}',
                                  ].join(' · '),
                                  style: TextStyle(
                                    color: context.mutedColor,
                                    fontSize: 13.5,
                                  ),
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
                          const SizedBox(height: 8),
                          // Real connections / followers
                          Wrap(
                            spacing: 14,
                            children: [
                              InkWell(
                                onTap: () => Nav.go(context, 'connections'),
                                child: Text(
                                  '${s.myConnections} connections',
                                  style: const TextStyle(
                                    color: Pal.tealDeep,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                              Text(
                                '${s.myFollowers} followers',
                                style: TextStyle(
                                  color: context.mutedColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                '${s.myFollowing} following',
                                style: TextStyle(
                                  color: context.mutedColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                          if (s.publicProfileLink.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: () =>
                                  copyProfileLink(context, s.publicProfileLink),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.link_rounded,
                                    size: 15,
                                    color: Pal.tealDeep,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      s.publicProfileLink.replaceFirst(
                                        'https://',
                                        '',
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Pal.tealDeep,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          // Open to · Add section · Edit · More
                          Wrap(
                            spacing: 9,
                            runSpacing: 9,
                            children: [
                              FilledButton(
                                onPressed: () => s.openToWork
                                    ? showOpenToEditor(context)
                                    : s.setOpenTo(enabled: true),
                                child: Text(
                                  s.openToWork ? 'Open to' : 'Open to work',
                                ),
                              ),
                              OutlinedButton(
                                onPressed: () => showAddSectionSheet(context),
                                child: const Text('Add section'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () =>
                                    Nav.go(context, 'edit_profile'),
                                icon: const Icon(Icons.edit_outlined, size: 17),
                                label: const Text('Edit profile'),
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

        // ── Open to work / Suggested / Dashboard / completeness ─────
        OpenToCard(
          enabled: s.openToWork,
          options: s.openTo,
          note: s.openToNote,
          editable: true,
        ),
        SuggestedPromptsCard(
          prompts: prompts,
          onAction: (prompt) {
            if (prompt.actionLabel == 'Turn on') {
              s.setOpenTo(enabled: true);
              toast(context, 'Open to work is on');
            } else {
              Nav.go(context, 'edit_profile');
            }
          },
        ),
        FeaturedCard(entries: s.featured, editable: true),
        InkWell(
          onTap: () => showAnalyticsDetail(context),
          child: ProfileDashboardCard(dashboard: s.myDashboard),
        ),
        ProfileCompletenessCard(
          percent: s.profileCompleteness,
          missingSteps: s.profileMissingSteps,
          onTap: () => Nav.go(context, 'edit_profile'),
        ),

        // ── About ─────────────────────────────────────────────────────
        AboutCard(
          about: s.about,
          onEdit: () => Nav.go(context, 'edit_profile'),
        ),

        // ── Services ──────────────────────────────────────────────────
        ProfileEntriesCard(
          title: 'Services',
          icon: Icons.design_services_outlined,
          entries: s.services,
          emptyText:
              'List the services clients can hire you for, e.g. Flutter app UI or AI chatbot setup.',
          onEdit: () => Nav.go(context, 'edit_profile'),
        ),

        // ── Activity ──────────────────────────────────────────────────
        const ActivityCard(member: null),

        // ── Experience (roles + internships) ──────────────────────────
        ProfileEntriesCard(
          title: 'Experience',
          icon: Icons.work_history_outlined,
          entries: [...s.experience, ...s.internships],
          emptyText:
              'No experience yet. Add internships and roles you have done, with the company name.',
          onEdit: () => Nav.go(context, 'edit_profile'),
        ),

        // ── Education ─────────────────────────────────────────────────
        ProfileEntriesCard(
          title: 'Education',
          icon: Icons.school_outlined,
          entries: s.education,
          emptyText:
              'Add your degree and university so clients know your background. Tap Edit to add it.',
          onEdit: () => Nav.go(context, 'edit_profile'),
        ),

        // ── Licenses & certifications ─────────────────────────────────
        ProfileEntriesCard(
          title: 'Licenses & certifications',
          icon: Icons.workspace_premium_outlined,
          entries: s.certificates,
          emptyText:
              'No certificates yet. Add courses or certifications you have completed.',
          onEdit: () => Nav.go(context, 'edit_profile'),
        ),

        // ── Projects ──────────────────────────────────────────────────
        ProfileEntriesCard(
          title: 'Projects',
          icon: Icons.folder_special_outlined,
          entries: s.profileProjects,
          emptyText:
              'Add your projects — they are part of your profile CV when you apply.',
          onEdit: () => Nav.go(context, 'edit_profile'),
        ),

        // ── Skills + endorsements ─────────────────────────────────────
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

        // ── Recommendations + Accomplishments ─────────────────────────
        const RecommendationsCard(),
        ProfileEntriesCard(
          title: 'Accomplishments',
          icon: Icons.military_tech_outlined,
          entries: [
            ...s.profileProjects,
            ...s.certificates,
            ...s.achievements,
          ],
          emptyText:
              'Projects, courses and certificates you add will group here.',
          onEdit: () => Nav.go(context, 'edit_profile'),
        ),

        // ── Interests + following ─────────────────────────────────────
        _section(
          'Interests',
          [
            if (s.interests.isEmpty && followingPeople.isEmpty)
              secondary(
                'Add interest topics and follow people or companies — they will show here.',
              ),
            if (s.interests.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [for (final interest in s.interests) tag(interest)],
              ),
            if (followingPeople.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Following',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
              const SizedBox(height: 6),
              for (final m in followingPeople.take(5))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: avatar(m.name, radius: 18, photoUrl: m.photoUrl),
                  title: Text(
                    m.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    m.role == 'client'
                        ? (m.company.isNotEmpty ? m.company : 'Company')
                        : (m.headline.isNotEmpty ? m.headline : m.skill),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    s.activeMemberId = m.id;
                    Nav.go(
                      context,
                      m.role == 'client' ? 'company_page' : 'talent_profile',
                    );
                  },
                ),
            ],
          ],
          action: 'Edit',
          onAction: () => Nav.go(context, 'edit_profile'),
        ),

        if (s.affiliationLabel.isNotEmpty)
          _section('Company', [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.business_outlined, color: Pal.tealDeep),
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

        ProfileEntriesCard(
          title: 'Achievements',
          icon: Icons.emoji_events_outlined,
          entries: s.achievements,
          emptyText:
              'No achievements yet. Add hackathon wins, awards or society roles.',
          onEdit: () => Nav.go(context, 'edit_profile'),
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
            const SizedBox(height: 12),
            TButton(
              'Gig analytics',
              outline: true,
              icon: Icons.auto_graph_outlined,
              onTap: () => Nav.go(context, 'gig_analytics'),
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
                      : 'Upload a photo of your student card. Your account will be activated after verification.',
                ),
              ),
            ],
          ),
          if (!s.myVerified && s.myVerificationStatus == 'rejected')
            FutureBuilder<Map<String, dynamic>?>(
              future: MemberDirectory.fetchProfile(s.uid),
              builder: (context, snap) {
                final fetched =
                    (snap.data?['verificationRejectionReason'] as String?)
                        ?.trim() ??
                    '';
                final reason = fetched.isNotEmpty
                    ? fetched
                    : s.verificationRejectionReason.trim();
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
                  ? 'Resubmit student card'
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
    ];
    final similarPeople = s.members
        .where((m) => !m.blocked && m.uid != s.uid)
        .toList()
      ..sort((a, b) {
        int score(TMember m) =>
            (m.university.isNotEmpty && m.university == s.university
                ? 2
                : 0) +
            m.skill
                .split(',')
                .where(
                  (x) => s.skills
                      .toLowerCase()
                      .contains(x.trim().toLowerCase()),
                )
                .length;
        return score(b).compareTo(score(a));
      });
    return TPage(
      title: 'My profile',
      tag: 'STUDENT / PROFILE',
      hero: false,
      maxWidth: 1180,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            // Wide: banner card + sections left, university /
            // people-also-viewed rail right. Mobile: stacked.
            if (constraints.maxWidth >= 1080) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: sections,
                    ),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 300,
                    child: Column(
                      children: [
                        if (s.university.trim().isNotEmpty ||
                            s.affiliationLabel.isNotEmpty)
                          TCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                tTitle('University / Company', size: 17),
                                const SizedBox(height: 8),
                                if (s.university.trim().isNotEmpty)
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(
                                      Icons.school_outlined,
                                      color: Pal.tealDeep,
                                    ),
                                    title: Text(s.university.trim()),
                                    subtitle: Text(
                                      [
                                        if (s.degree.trim().isNotEmpty)
                                          s.degree.trim(),
                                        'Semester ${s.semester}',
                                      ].join(' · '),
                                    ),
                                  ),
                                if (s.affiliationLabel.isNotEmpty)
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(
                                      Icons.business_outlined,
                                      color: Pal.tealDeep,
                                    ),
                                    title: Text(s.affiliationLabel),
                                  ),
                              ],
                            ),
                          ),
                        PeopleAlsoViewedCard(people: similarPeople),
                      ],
                    ),
                  ),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: sections,
            );
          },
        ),
      ],
    );
  }
}
