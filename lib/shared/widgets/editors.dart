import '../pick_photo.dart';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'media.dart';
import '../../data/member_directory.dart';
import '../../data/roll_claims.dart';
import '../../data/store.dart';
import 'guards.dart';
import 'pieces.dart';
import 'university_field.dart';
import '../../core/deep_link.dart';
import '../../core/router.dart';
import '../../core/theme.dart';
import '../../core/config/access_config.dart';
import '../../core/parity.dart';
import '../../core/structure.dart';
import '../../features/opportunities/domain/opportunity.dart'
    show pakistanProvinces;
import '../../features/student/domain/linkedin_profile.dart';

class EntryEditor extends StatefulWidget {
  const EntryEditor({super.key, required this.mode, this.initialKind});
  final String mode;

  /// Pre-selected post kind ('Photo' / 'Project') from home shortcuts.
  final String? initialKind;
  @override
  State<EntryEditor> createState() => _EntryEditorState();
}

class _EntryEditorState extends State<EntryEditor> {
  final keyForm = GlobalKey<FormState>();
  final a = TextEditingController(),
      b = TextEditingController(),
      c = TextEditingController(),
      d = TextEditingController();
  // Edit-profile extras (headline / university / location live on the
  // users/{uid} document; the store does not carry them).
  final headline = TextEditingController(),
      university = TextEditingController(),
      location = TextEditingController();
  // LinkedIn-style sections, one entry per line: "Title | Detail | Year".
  final education = TextEditingController(),
      certificates = TextEditingController(),
      achievements = TextEditingController();
  final company = TextEditingController(), city = TextEditingController();
  // Student CV fields + company affiliation.
  final degree = TextEditingController(),
      cgpa = TextEditingController(),
      profileProjects = TextEditingController(),
      internships = TextEditingController(),
      affiliationRole = TextEditingController();
  String affiliationCompanyId = '';
  // LinkedIn-style profile fields (username / services /
  // experience / interests / contact privacy).
  final username = TextEditingController(),
      services = TextEditingController(),
      experience = TextEditingController(),
      interests = TextEditingController(),
      phone = TextEditingController();
  String contactPrivacy = 'connections';
  bool showPhone = false;
  // Opportunity-eligibility fields (users/{uid}.gender/province).
  String gender = '';
  String province = '';
  String businessType = 'Startup';
  String industry = 'Technology';
  bool photoRemoved = false;
  String category = 'Development';
  bool initialized = false;
  String kind = 'Update';
  String audience = 'anyone';
  DateTime? scheduledAt;
  DateTime? eventAt;
  final eventLocation = TextEditingController();
  final pollOptions = List.generate(4, (_) => TextEditingController());
  Uint8List? mediaBytes;
  String? mediaName;
  bool uploading = false;
  double uploadProgress = 0;
  final ImagePicker picker = ImagePicker();
  Future<void> pickMedia(String type) async {
    try {
      final XFile? file = await pickPhoto(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 75,
      );
      if (file == null || !mounted) return;
      final size = await file.length();
      if (size > 5 * 1024 * 1024) {
        if (mounted) toast(context, 'Choose an image smaller than 5 MB');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        kind = type;
        mediaBytes = bytes;
        mediaName = file.name;
      });
    } catch (error) {
      if (mounted) toast(context, 'Media selection unavailable: $error');
    }
  }

  Future<void> pickVideo() async {
    try {
      final XFile? file = await picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 2),
      );
      if (file == null || !mounted) return;
      final size = await file.length();
      if (size > 20 * 1024 * 1024) {
        if (mounted) {
          toast(context, 'Choose a video smaller than 20 MB');
        }
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        kind = 'Video';
        mediaBytes = bytes;
        mediaName = file.name;
      });
    } catch (error) {
      if (mounted) toast(context, 'Video selection unavailable: $error');
    }
  }

  Future<void> pickDocument() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );
      final file = result?.files.firstOrNull;
      if (file == null || file.bytes == null || !mounted) return;
      if (file.size > 10 * 1024 * 1024) {
        toast(context, 'Choose a PDF smaller than 10 MB');
        return;
      }
      setState(() {
        kind = 'Document';
        mediaBytes = file.bytes;
        mediaName = file.name;
      });
    } catch (error) {
      if (mounted) toast(context, 'Document selection unavailable: $error');
    }
  }

  Future<String?> uploadPicked(String folder) async {
    if (mediaBytes == null || mediaName == null) return null;
    final s = TalaashScope.of(context);
    setState(() {
      uploading = true;
      uploadProgress = 0;
    });
    try {
      final url = kind == 'Document'
          ? await s.uploadChatAttachment(mediaBytes!, mediaName!)
          : kind == 'Video'
          ? await s.uploadVideo(
              mediaBytes!,
              mediaName!,
              onProgress: (v) {
                if (mounted) setState(() => uploadProgress = v);
              },
            )
          : await s.uploadImage(
              folder,
              mediaBytes!,
              mediaName!,
              onProgress: (v) {
                if (mounted) setState(() => uploadProgress = v);
              },
            );
      return url;
    } catch (e) {
      if (mounted) toast(context, '$e');
      return null;
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  Widget imagePickerRow(String label) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 6),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: uploading ? null : () => pickMedia('Photo'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            side: const BorderSide(color: Pal.olive, width: 1.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            foregroundColor: Pal.tealDeep,
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
          ),
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(mediaName == null ? label : 'Change image'),
        ),
      ),
      SelectedMediaPreview(bytes: mediaBytes, name: mediaName),
      if (uploading) ...[
        LinearProgressIndicator(
          value: uploadProgress > 0 ? uploadProgress : null,
        ),
        const SizedBox(height: 6),
        secondary('Uploading ${(uploadProgress * 100).round()}%'),
      ],
    ],
  );
  @override
  void dispose() {
    a.dispose();
    b.dispose();
    c.dispose();
    d.dispose();
    headline.dispose();
    university.dispose();
    location.dispose();
    education.dispose();
    certificates.dispose();
    achievements.dispose();
    company.dispose();
    city.dispose();
    degree.dispose();
    cgpa.dispose();
    profileProjects.dispose();
    internships.dispose();
    affiliationRole.dispose();
    username.dispose();
    services.dispose();
    experience.dispose();
    interests.dispose();
    phone.dispose();
    eventLocation.dispose();
    for (final c in pollOptions) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final mode = widget.mode;
    if (!initialized) {
      initialized = true;
      if (widget.initialKind != null &&
          [
            'Update',
            'Photo',
            'Video',
            'Article',
            'Project',
            'Event',
            'Celebration',
            'Poll',
            'Document',
          ].contains(widget.initialKind)) {
        kind = widget.initialKind!;
        // Home Video/Photo shortcuts open the picker straight away.
        if (mode == 'create_post' && (kind == 'Photo' || kind == 'Video')) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            kind == 'Video' ? pickVideo() : pickMedia('Photo');
          });
        }
      }
      if (mode == 'edit_profile') {
        education.text = formatProfileEntries(s.education);
        certificates.text = formatProfileEntries(s.certificates);
        achievements.text = formatProfileEntries(s.achievements);
        degree.text = s.degree;
        cgpa.text = Cgpa.format(s.cgpa);
        profileProjects.text = formatProfileEntries(s.profileProjects);
        internships.text = formatProfileEntries(s.internships);
        affiliationRole.text = s.companyRole;
        affiliationCompanyId = s.companyId;
        username.text = s.username;
        services.text = formatProfileEntries(s.services);
        experience.text = formatProfileEntries(s.experience);
        interests.text = s.interests.join(', ');
        phone.text = s.phone;
        contactPrivacy = s.contactPrivacy;
        showPhone = s.showPhone;
        if (headline.text.isEmpty) headline.text = s.headline;
        gender = s.gender;
        province = s.province;
        if (city.text.isEmpty) city.text = s.city;
        MemberDirectory.fetchProfile(s.uid).then((doc) {
          if (!mounted || doc == null) return;
          setState(() {
            if (headline.text.isEmpty) {
              headline.text = doc['headline'] as String? ?? '';
            }
            if (username.text.isEmpty) {
              username.text = doc['username'] as String? ?? '';
            }
            if (services.text.isEmpty) {
              services.text = formatProfileEntries(
                profileEntriesFrom(doc['services']),
              );
            }
            if (experience.text.isEmpty) {
              experience.text = formatProfileEntries(
                profileEntriesFrom(doc['experience']),
              );
            }
            if (interests.text.isEmpty) {
              interests.text = interestsFrom(doc['interests']).join(', ');
            }
            // Phone is a private doc now; s.phone already holds it.
            contactPrivacy = ContactPrivacy.fromValue(
              doc['contactPrivacy'],
            ).value;
            showPhone = doc['showPhone'] == true;
            university.text = doc['university'] as String? ?? '';
            location.text = doc['location'] as String? ?? '';
            company.text = doc['company'] as String? ?? '';
            city.text = doc['city'] as String? ?? '';
            if (degree.text.isEmpty)
              degree.text = doc['degree'] as String? ?? '';
            if (cgpa.text.isEmpty) {
              cgpa.text = Cgpa.format((doc['cgpa'] as num?)?.toDouble());
            }
            if (profileProjects.text.isEmpty) {
              profileProjects.text = formatProfileEntries(
                profileEntriesFrom(doc['projects']),
              );
            }
            if (internships.text.isEmpty) {
              internships.text = formatProfileEntries(
                profileEntriesFrom(doc['internships']),
              );
            }
            if (affiliationRole.text.isEmpty) {
              affiliationRole.text = doc['companyRole'] as String? ?? '';
            }
            if (affiliationCompanyId.isEmpty) {
              affiliationCompanyId = doc['companyId'] as String? ?? '';
            }
            if (gender.isEmpty) gender = doc['gender'] as String? ?? '';
            if (province.isEmpty) {
              province = doc['province'] as String? ?? '';
            }
            final bt = doc['businessType'] as String? ?? '';
            if (businessTypes.contains(bt)) businessType = bt;
            final ind = doc['industry'] as String? ?? '';
            if (industries.contains(ind)) industry = ind;
            // Store may not have loaded sections yet on first frame.
            if (education.text.isEmpty) {
              education.text = formatProfileEntries(
                profileEntriesFrom(doc['education']),
              );
            }
            if (certificates.text.isEmpty) {
              certificates.text = formatProfileEntries(
                profileEntriesFrom(doc['certificates']),
              );
            }
            if (achievements.text.isEmpty) {
              achievements.text = formatProfileEntries(
                profileEntriesFrom(doc['achievements']),
              );
            }
          });
        });
      }
      if (mode == 'edit_gig') {
        final g = s.gig(s.activeGigId);
        if (g != null) {
          a.text = g.title;
          b.text = '${g.price}';
          c.text = g.description;
          category = g.category;
        }
      }
      if (mode == 'edit_project') {
        final p = s.project(s.activeProjectId);
        if (p != null) {
          a.text = p.title;
          b.text = '${p.budget}';
          c.text = p.description;
          category = p.category;
        }
      }
      if (mode == 'edit_profile') {
        a.text = s.name;
        b.text = s.about;
        c.text = s.skills;
        d.text = '${s.semester}';
      }
    }
    final isPost = mode == 'create_post',
        isPortfolio = mode == 'add_portfolio_project',
        isProfile = mode == 'edit_profile',
        isGig = mode.contains('gig'),
        isEdit = mode.startsWith('edit_');
    final title =
        {
          'create_post': 'Create Post',
          'create_gig': 'Create Gig',
          'edit_gig': 'Edit Gig',
          'post_project': 'Post Project',
          'edit_project': 'Edit Project',
          'edit_profile': 'Edit Profile',
          'add_portfolio_project': 'Add Portfolio Project',
        }[mode] ??
        'Create';
    if (mode == 'edit_project') {
      final p = s.projects.where((x) => x.id == s.activeProjectId).firstOrNull;
      if (p == null || p.ownerId != s.uid) {
        return TPage(
          title: 'Edit Project',
          tag: 'CLIENT / PROJECTS',
          subtitle: 'Only the project owner can edit this brief.',
          children: [
            TCard(
              child: secondary(
                p == null
                    ? 'This project could not be found.'
                    : 'This project belongs to another client, so it cannot be edited from your account.',
              ),
            ),
            TButton(
              'Back to my projects',
              icon: Icons.work_outline,
              onTap: () => Nav.replace(context, 'my_projects'),
            ),
          ],
        );
      }
    }
    return TPage(
      title: title,
      tag: 'CREATE / MANAGE',
      subtitle:
          'Complete the fields below. Changes are saved to your Talaash account.',
      children: [
        TCard(
          child: Form(
            key: keyForm,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isPost) ...[
                  Row(
                    children: [
                      avatar(
                        s.name.isEmpty ? 'You' : s.name,
                        radius: 18,
                        photoUrl: s.photoUrl.isEmpty ? null : s.photoUrl,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.name.isEmpty ? 'You' : s.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            DropdownButton<String>(
                              value: audience,
                              isDense: true,
                              underline: const SizedBox.shrink(),
                              items: const [
                                DropdownMenuItem(
                                  value: 'anyone',
                                  child: Text('Anyone'),
                                ),
                                DropdownMenuItem(
                                  value: 'connections',
                                  child: Text('Connections only'),
                                ),
                              ],
                              onChanged: (v) =>
                                  setState(() => audience = v ?? audience),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: scheduledAt == null
                            ? 'Schedule post'
                            : 'Scheduled — tap to change',
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 90),
                            ),
                            initialDate:
                                scheduledAt ??
                                DateTime.now().add(const Duration(days: 1)),
                          );
                          if (date == null || !context.mounted) return;
                          final time = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.fromDateTime(
                              scheduledAt ?? DateTime.now(),
                            ),
                          );
                          if (time == null) return;
                          setState(
                            () => scheduledAt = DateTime(
                              date.year,
                              date.month,
                              date.day,
                              time.hour,
                              time.minute,
                            ),
                          );
                        },
                        icon: Icon(
                          scheduledAt == null
                              ? Icons.schedule_rounded
                              : Icons.schedule_send_rounded,
                          color: scheduledAt == null ? null : Pal.tealDeep,
                        ),
                      ),
                    ],
                  ),
                  if (scheduledAt != null)
                    Row(
                      children: [
                        secondary(
                          'Scheduled for ${scheduledAt!.day}/${scheduledAt!.month}/${scheduledAt!.year} '
                          '${scheduledAt!.hour.toString().padLeft(2, '0')}:${scheduledAt!.minute.toString().padLeft(2, '0')}',
                        ),
                        TextButton(
                          onPressed: () => setState(() => scheduledAt = null),
                          child: const Text('Post now instead'),
                        ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  TInput(
                    'What have you been working on?',
                    controller: a,
                    validator: requiredText,
                    maxLines: 5,
                    maxLength: Limits.description,
                    hint: 'Share a win, a project or a question...',
                  ),
                  const Text(
                    'Type of update',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 9,
                    children: [
                      for (final k in [
                        'Update',
                        'Photo',
                        'Video',
                        'Article',
                        'Project',
                        'Event',
                        'Celebration',
                        'Poll',
                        'Document',
                      ])
                        ChoiceChip(
                          label: Text(k),
                          selected: kind == k,
                          onSelected: (_) {
                            if (k == 'Photo') {
                              pickMedia(k);
                            } else if (k == 'Video') {
                              pickVideo();
                            } else if (k == 'Document') {
                              pickDocument();
                            } else {
                              setState(() {
                                kind = k;
                                mediaBytes = null;
                                mediaName = null;
                              });
                            }
                          },
                        ),
                    ],
                  ),
                  SelectedMediaPreview(
                    bytes: mediaBytes,
                    name: mediaName,
                    video: kind == 'Video',
                  ),
                  if (kind == 'Poll') ...[
                    const SizedBox(height: 10),
                    for (var i = 0; i < pollOptions.length; i++)
                      TInput(
                        'Option ${i + 1}${i < 2 ? '' : ' (optional)'}',
                        controller: pollOptions[i],
                        maxLength: 80,
                      ),
                  ],
                  if (kind == 'Event') ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365),
                          ),
                          initialDate:
                              eventAt ??
                              DateTime.now().add(const Duration(days: 7)),
                        );
                        if (date == null || !context.mounted) return;
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.fromDateTime(
                            eventAt ?? DateTime.now(),
                          ),
                        );
                        if (time == null) return;
                        setState(
                          () => eventAt = DateTime(
                            date.year,
                            date.month,
                            date.day,
                            time.hour,
                            time.minute,
                          ),
                        );
                      },
                      icon: const Icon(Icons.event_rounded),
                      label: Text(
                        eventAt == null
                            ? 'Pick event date & time'
                            : '${eventAt!.day}/${eventAt!.month}/${eventAt!.year} '
                                  '${eventAt!.hour.toString().padLeft(2, '0')}:${eventAt!.minute.toString().padLeft(2, '0')}',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TInput(
                      'Event location (optional)',
                      controller: eventLocation,
                      maxLength: 120,
                      icon: Icons.place_outlined,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 4,
                    children: [
                      for (final (icon, label, action)
                          in <(IconData, String, VoidCallback)>[
                            (
                              Icons.videocam_outlined,
                              'Video',
                              () => pickVideo(),
                            ),
                            (
                              Icons.photo_outlined,
                              'Photo',
                              () => pickMedia('Photo'),
                            ),
                            (
                              Icons.event_rounded,
                              'Event',
                              () => setState(() => kind = 'Event'),
                            ),
                            (
                              Icons.celebration_outlined,
                              'Celebration',
                              () => setState(() => kind = 'Celebration'),
                            ),
                            (
                              Icons.work_outline,
                              'Job',
                              () => Nav.go(
                                context,
                                s.role == 'client'
                                    ? 'create_gig'
                                    : 'opportunities',
                              ),
                            ),
                            (
                              Icons.poll_outlined,
                              'Poll',
                              () => setState(() => kind = 'Poll'),
                            ),
                            (
                              Icons.description_outlined,
                              'Document',
                              () => pickDocument(),
                            ),
                          ])
                        TextButton.icon(
                          onPressed: action,
                          icon: Icon(icon, size: 18),
                          label: Text(label),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  secondary(
                    kind == 'Article'
                        ? 'Articles are long-form posts. Write the full piece above.'
                        : 'Photos and videos upload to your Talaash storage and appear in the feed.',
                  ),
                ] else if (isProfile) ...[
                  TInput(
                    'Full name',
                    controller: a,
                    validator: requiredText,
                    maxLength: Limits.name,
                    icon: Icons.person_outline,
                    hint: 'Your full name',
                  ),
                  TInput(
                    'Headline',
                    controller: headline,
                    icon: Icons.badge_outlined,
                    hint: 'Flutter developer · AI enthusiast',
                    helper: 'Shown under your name, LinkedIn-style. Optional.',
                  ),
                  TInput(
                    'Username (optional)',
                    controller: username,
                    icon: Icons.alternate_email_rounded,
                    hint: 'ali-raza',
                    helper:
                        'Your public link: talaash.microx.tech/in/username. '
                        'Lowercase letters, numbers and hyphens.',
                    validator: (v) => usernameError(v ?? ''),
                  ),
                  TInput(
                    'About (optional)',
                    controller: b,
                    maxLines: 3,
                    maxLength: Limits.bio,
                    helper:
                        'Who you are, what you build, what you are looking for.',
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() {
                        b.text = templateDescription(
                          role: s.role,
                          name: a.text,
                          skills: c.text,
                          company: company.text,
                          businessType: businessType,
                          industry: industry,
                          city: city.text,
                          institute: university.text,
                        );
                      }),
                      icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                      label: const Text('Suggest with AI (template)'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (s.role == 'client') ...[
                    TInput(
                      'Company / startup name',
                      controller: company,
                      maxLength: Limits.company,
                      icon: Icons.business_outlined,
                      hint: 'Your company or startup',
                    ),
                    const Text(
                      'Business type',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: businessType,
                      items: [
                        for (final v in businessTypes)
                          DropdownMenuItem(value: v, child: Text(v)),
                      ],
                      onChanged: (v) =>
                          setState(() => businessType = v ?? businessType),
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      'Industry',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: industry,
                      items: [
                        for (final v in industries)
                          DropdownMenuItem(value: v, child: Text(v)),
                      ],
                      onChanged: (v) =>
                          setState(() => industry = v ?? industry),
                    ),
                    const SizedBox(height: 15),
                    TInput(
                      'City',
                      controller: city,
                      maxLength: Limits.city,
                      icon: Icons.location_city_outlined,
                      hint: 'Your city',
                    ),
                  ],
                  TInput(
                    'Skills (optional)',
                    controller: c,
                    icon: Icons.bolt_outlined,
                    hint: 'Flutter, AI, Python',
                    helper:
                        'Separate skills with commas (max 15). Smart matching uses these.',
                    validator: Skills.validate,
                  ),
                  PakistanUniversityField(controller: university),
                  TInput(
                    'Location (optional)',
                    controller: location,
                    icon: Icons.location_on_outlined,
                    hint: 'City, Pakistan',
                  ),
                  if (s.role != 'client') ...[
                    TInput(
                      'Degree (optional)',
                      controller: degree,
                      maxLength: Limits.degree,
                      icon: Icons.school_outlined,
                      hint: 'BS Computer Science',
                    ),
                    TInput(
                      'CGPA (optional)',
                      controller: cgpa,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      icon: Icons.grade_outlined,
                      hint: '3.50',
                      helper: 'Between 0 and 4. Leave blank to not share it.',
                      validator: Cgpa.validate,
                    ),
                    const Text(
                      'Gender (optional)',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: gender,
                      items: const [
                        DropdownMenuItem(
                          value: '',
                          child: Text('Prefer not to say'),
                        ),
                        DropdownMenuItem(
                          value: 'female',
                          child: Text('Female'),
                        ),
                        DropdownMenuItem(value: 'male', child: Text('Male')),
                      ],
                      onChanged: (v) => setState(() => gender = v ?? ''),
                    ),
                    const SizedBox(height: 6),
                    secondary(
                      'Used only to check eligibility for '
                      'opportunities (e.g. women-only scholarships).',
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      'Province (optional)',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: pakistanProvinces.contains(province)
                          ? province
                          : '',
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Not specified'),
                        ),
                        for (final p in pakistanProvinces)
                          DropdownMenuItem(value: p, child: Text(p)),
                      ],
                      onChanged: (v) => setState(() => province = v ?? ''),
                    ),
                    const SizedBox(height: 15),
                    TInput(
                      'City (optional)',
                      controller: city,
                      maxLength: Limits.city,
                      icon: Icons.location_city_outlined,
                      hint: 'Your city',
                      helper:
                          'Used for opportunity eligibility '
                          '(e.g. Sahiwal-only internships).',
                    ),
                    TInput(
                      'Projects (optional)',
                      controller: profileProjects,
                      maxLines: 3,
                      icon: Icons.folder_special_outlined,
                      hint: 'Talaash app | Flutter + Firebase | 2026',
                      helper:
                          'One entry per line: Project | Tools / detail | Year.',
                    ),
                    TInput(
                      'Internships (optional)',
                      controller: internships,
                      maxLines: 3,
                      icon: Icons.work_history_outlined,
                      hint: 'Flutter Intern | Micro X | 2026',
                      helper: 'One entry per line: Role | Company | Year.',
                    ),
                  ],
                  TInput(
                    'Services (optional)',
                    controller: services,
                    maxLines: 3,
                    icon: Icons.design_services_outlined,
                    hint: 'Flutter app UI | From PKR 15,000 | 3 days',
                    helper:
                        'One service per line: Service | Detail | Price/time.',
                  ),
                  TInput(
                    'Experience (optional)',
                    controller: experience,
                    maxLines: 3,
                    icon: Icons.work_outline_rounded,
                    hint: 'Freelance Flutter Developer | Remote | 2025-2026',
                    helper: 'One entry per line: Role | Company | Period.',
                  ),
                  TInput(
                    'Interests (optional)',
                    controller: interests,
                    icon: Icons.interests_outlined,
                    hint: 'AI, startups, TechVoyage Society',
                    helper: 'Separate interests with commas (max 20).',
                  ),
                  const Text(
                    'Contact info privacy',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: contactPrivacy,
                    items: [
                      for (final option in ContactPrivacy.values)
                        DropdownMenuItem(
                          value: option.value,
                          child: Text(option.label),
                        ),
                    ],
                    onChanged: (v) =>
                        setState(() => contactPrivacy = v ?? contactPrivacy),
                  ),
                  const SizedBox(height: 6),
                  secondary(
                    'Who can see your email and phone on your profile. '
                    'Connections-only is the safe default.',
                  ),
                  const SizedBox(height: 15),
                  TInput(
                    'Phone (optional)',
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    icon: Icons.phone_outlined,
                    hint: '03XX-XXXXXXX',
                    helper: 'Only shown when the switch below is on.',
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Show phone in contact info',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    value: showPhone,
                    onChanged: (v) => setState(() => showPhone = v),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Company affiliation (optional)',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue:
                        s.companies.any((c) => c.uid == affiliationCompanyId)
                        ? affiliationCompanyId
                        : '',
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('No company'),
                      ),
                      for (final c in s.companies)
                        DropdownMenuItem(
                          value: c.uid,
                          child: Text(
                            companyDisplayName(c.company, c.name),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) =>
                        setState(() => affiliationCompanyId = v ?? ''),
                  ),
                  const SizedBox(height: 15),
                  if (affiliationCompanyId.isNotEmpty)
                    TInput(
                      'Your role there',
                      controller: affiliationRole,
                      maxLength: Affiliation.maxRole,
                      icon: Icons.badge_outlined,
                      hint: 'Flutter Intern',
                      helper: 'Shown on your profile and the company page.',
                    ),
                  TInput(
                    'Education (optional)',
                    controller: education,
                    maxLines: 3,
                    icon: Icons.school_outlined,
                    hint: 'BS Computer Science | COMSATS University | 2027',
                    helper: 'One entry per line: Degree | University | Year.',
                  ),
                  TInput(
                    'Certificates (optional)',
                    controller: certificates,
                    maxLines: 3,
                    icon: Icons.workspace_premium_outlined,
                    hint: 'Flutter Development | Google | 2026',
                    helper: 'One entry per line: Certificate | Issuer | Year.',
                  ),
                  TInput(
                    'Achievements (optional)',
                    controller: achievements,
                    maxLines: 3,
                    icon: Icons.emoji_events_outlined,
                    hint: 'Hackathon winner | TechVoyage Society | 2026',
                    helper: 'One entry per line: Achievement | Where | Year.',
                  ),
                  TInput(
                    'Semester',
                    controller: d,
                    keyboardType: TextInputType.number,
                    icon: Icons.school_outlined,
                    hint: '6',
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      return n == null || n < 1 || n > 12
                          ? 'Enter semester 1–12'
                          : null;
                    },
                  ),
                  if (s.photoUrl.isNotEmpty &&
                      !photoRemoved &&
                      mediaBytes == null)
                    Row(
                      children: [
                        avatar(s.name, radius: 26, photoUrl: s.photoUrl),
                        const SizedBox(width: 12),
                        Expanded(child: secondary('Current profile photo')),
                        TextButton.icon(
                          onPressed: () => setState(() => photoRemoved = true),
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Remove photo'),
                        ),
                      ],
                    ),
                  if (photoRemoved)
                    secondary('Photo will be removed when you save.'),
                  imagePickerRow(
                    s.role == 'client'
                        ? (s.photoUrl.isEmpty || photoRemoved
                              ? 'Add company logo'
                              : 'Change company logo')
                        : (s.photoUrl.isEmpty || photoRemoved
                              ? 'Add profile photo'
                              : 'Change profile photo'),
                  ),
                ] else if (isPortfolio) ...[
                  TInput(
                    'Project name',
                    controller: a,
                    validator: requiredText,
                    icon: Icons.folder_special_outlined,
                  ),
                  TInput(
                    'Project description',
                    controller: c,
                    maxLines: 3,
                    validator: requiredText,
                    helper: 'What you built, tools used and the result.',
                  ),
                  imagePickerRow('Add project image'),
                ] else ...[
                  TInput(
                    isGig ? 'Gig title' : 'Project title',
                    controller: a,
                    icon: Icons.title_rounded,
                    hint: isGig
                        ? 'I will build your Flutter app UI'
                        : 'Need a landing page for my shop',
                    helper: 'Clear titles get more clicks.',
                    maxLength: Limits.title,
                    validator: (v) => v == null || v.trim().length < 6
                        ? 'Title must have at least 6 characters'
                        : null,
                  ),
                  TInput(
                    isGig ? 'Starting price (PKR)' : 'Budget (PKR)',
                    controller: b,
                    keyboardType: TextInputType.number,
                    validator: positivePrice,
                    icon: Icons.payments_outlined,
                    hint: '15000',
                  ),
                  const Text(
                    'Category',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(
                        Icons.category_outlined,
                        color: Pal.tealDeep,
                        size: 21,
                      ),
                    ),
                    items: [
                      for (final v in [
                        'Development',
                        'Design',
                        'AI & Data',
                        'Writing',
                        'Marketing',
                      ])
                        DropdownMenuItem(value: v, child: Text(v)),
                    ],
                    onChanged: (v) => setState(() => category = v ?? category),
                  ),
                  const SizedBox(height: 15),
                  TInput(
                    'Detailed description',
                    controller: c,
                    maxLines: 5,
                    maxLength: Limits.description,
                    helper:
                        'What is included, delivery time and what you need from the client.',
                    validator: (v) => v == null || v.trim().length < 20
                        ? 'Description must have at least 20 characters'
                        : null,
                  ),
                ],
                const SizedBox(height: 14),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: a,
                  builder: (context, value, _) => LoadingButton(
                    label: isPost
                        ? (scheduledAt != null ? 'Schedule' : 'Post')
                        : isEdit
                        ? 'Save changes'
                        : 'Publish',
                    icon: Icons.check_rounded,
                    busy: uploading,
                    onTap: isPost && value.text.trim().isEmpty
                        ? null
                        : () async {
                            if (uploading || !keyForm.currentState!.validate())
                              return;
                            if (isPost) {
                              if (kind == 'Photo' && mediaName == null) {
                                toast(
                                  context,
                                  'Select a photo before publishing',
                                );
                                return;
                              }
                              if (kind == 'Video' && mediaName == null) {
                                toast(
                                  context,
                                  'Select a video before publishing',
                                );
                                return;
                              }
                              if (kind == 'Document' && mediaName == null) {
                                toast(
                                  context,
                                  'Select a PDF before publishing',
                                );
                                return;
                              }
                              final options = pollOptions
                                  .map((c) => c.text.trim())
                                  .where((t) => t.isNotEmpty)
                                  .toList();
                              if (kind == 'Poll' && options.length < 2) {
                                toast(context, 'Add at least two poll options');
                                return;
                              }
                              if (kind == 'Event' && eventAt == null) {
                                toast(context, 'Pick the event date and time');
                                return;
                              }
                              // Validate before uploading: a rejected post
                              // must not leave an orphaned image behind
                              // (unsigned uploads cannot be deleted after).
                              final preError = s.postPublishError(
                                a.text.trim(),
                              );
                              if (preError != null) {
                                toast(context, preError);
                                return;
                              }
                              String? url;
                              if (kind == 'Photo' ||
                                  kind == 'Video' ||
                                  kind == 'Document') {
                                url = await uploadPicked('posts');
                                if (url == null) return;
                              }
                              if (!context.mounted) return;
                              final postError = s.createPost(
                                a.text.trim(),
                                kind,
                                mediaBytes: mediaBytes,
                                mediaName: mediaName,
                                mediaUrl: url,
                                audience: audience,
                                scheduledAt: scheduledAt,
                                pollOptions: kind == 'Poll'
                                    ? options
                                    : const [],
                                eventAt: kind == 'Event' ? eventAt : null,
                                eventLocation: kind == 'Event'
                                    ? eventLocation.text.trim()
                                    : '',
                              );
                              if (postError != null) {
                                toast(context, postError);
                                return;
                              }
                              toast(
                                context,
                                scheduledAt != null
                                    ? 'Post scheduled'
                                    : 'Post published',
                              );
                              Nav.replace(context, 'student_home');
                            } else if (isProfile) {
                              final affiliationError = Affiliation.validate(
                                companyId: affiliationCompanyId,
                                role: affiliationRole.text,
                                myUid: s.uid,
                              );
                              if (affiliationError != null) {
                                toast(context, affiliationError);
                                return;
                              }
                              final usernameClaimError = await s.claimUsername(
                                username.text,
                              );
                              if (!context.mounted) return;
                              if (usernameClaimError != null) {
                                toast(context, usernameClaimError);
                                return;
                              }
                              String? url;
                              if (mediaBytes != null) {
                                url = await uploadPicked('profile');
                                if (url == null) return;
                              }
                              if (!context.mounted) return;
                              if (photoRemoved && url == null) s.photoUrl = '';
                              final affiliated = s.companies
                                  .where((x) => x.uid == affiliationCompanyId)
                                  .firstOrNull;
                              s.editProfile(
                                a.text.trim(),
                                b.text.trim(),
                                c.text.trim(),
                                int.tryParse(d.text) ?? s.semester,
                                nextPhotoUrl: url,
                                nextEducation: parseProfileEntries(
                                  education.text,
                                ),
                                nextCertificates: parseProfileEntries(
                                  certificates.text,
                                ),
                                nextAchievements: parseProfileEntries(
                                  achievements.text,
                                ),
                                nextUniversity: university.text.trim(),
                                nextDegree: degree.text.trim(),
                                nextCgpa: Cgpa.parse(cgpa.text),
                                clearCgpa: cgpa.text.trim().isEmpty,
                                nextProjects: parseProfileEntries(
                                  profileProjects.text,
                                ),
                                nextInternships: parseProfileEntries(
                                  internships.text,
                                ),
                                nextCompanyId: affiliationCompanyId,
                                nextCompanyName: affiliated == null
                                    ? ''
                                    : companyDisplayName(
                                        affiliated.company,
                                        affiliated.name,
                                      ),
                                nextCompanyRole: affiliationCompanyId.isEmpty
                                    ? ''
                                    : affiliationRole.text.trim(),
                                nextGender: gender,
                                nextProvince: province,
                                nextCity: city.text.trim(),
                                nextHeadline: headline.text.trim(),
                                nextServices: parseProfileEntries(
                                  services.text,
                                ),
                                nextExperience: parseProfileEntries(
                                  experience.text,
                                ),
                                nextInterests: parseInterests(interests.text),
                                nextContactPrivacy: contactPrivacy,
                                nextPhone: phone.text.trim(),
                                nextShowPhone: showPhone,
                              );
                              await MemberDirectory.updateOwnProfile(s.uid, {
                                'headline': headline.text.trim(),
                                'university': university.text.trim(),
                                'location': location.text.trim(),
                                if (s.role == 'client') ...{
                                  'company': company.text.trim(),
                                  'businessType': businessType,
                                  'industry': industry,
                                  'city': city.text.trim(),
                                },
                                if (photoRemoved && url == null) 'photoUrl': '',
                              });
                              if (!context.mounted) return;
                              toast(context, 'Profile saved');
                              Navigator.pop(context);
                            } else if (isPortfolio) {
                              final duplicate = s.portfolio.any(
                                (item) =>
                                    item.trim().toLowerCase() ==
                                    a.text.trim().toLowerCase(),
                              );
                              if (duplicate) {
                                final replace = await confirmAction(
                                  context,
                                  title: 'Project already in portfolio',
                                  message:
                                      '"${a.text.trim()}" is already in your portfolio. Saving again will replace its description and image. Continue?',
                                  confirmLabel: 'Replace it',
                                  destructive: false,
                                );
                                if (!replace || !context.mounted) return;
                              }
                              String url = '';
                              if (mediaBytes != null) {
                                final uploaded = await uploadPicked(
                                  'portfolio',
                                );
                                if (uploaded == null) return;
                                url = uploaded;
                              }
                              if (!context.mounted) return;
                              s.addPortfolio(
                                a.text.trim(),
                                description: c.text.trim(),
                                imageUrl: url,
                              );
                              toast(context, 'Portfolio updated');
                              Nav.replace(context, 'portfolio');
                            } else if (isGig) {
                              if (isEdit) {
                                final g = s.gig(s.activeGigId);
                                if (g != null)
                                  s.editGig(
                                    g,
                                    a.text.trim(),
                                    category,
                                    int.parse(b.text),
                                    c.text.trim(),
                                  );
                                toast(context, 'Gig updated');
                                Nav.replace(context, 'gig_details');
                              } else {
                                s.createGig(
                                  a.text.trim(),
                                  category,
                                  int.parse(b.text),
                                  c.text.trim(),
                                );
                                toast(context, 'Gig published');
                                Nav.replace(context, 'my_gigs');
                              }
                            } else {
                              if (isEdit) {
                                final p = s.projects
                                    .where((x) => x.id == s.activeProjectId)
                                    .firstOrNull;
                                if (p == null || p.ownerId != s.uid) {
                                  toast(
                                    context,
                                    'Only the project owner can edit this project',
                                  );
                                  return;
                                }
                                s.editProject(
                                  p,
                                  a.text.trim(),
                                  category,
                                  int.parse(b.text),
                                  c.text.trim(),
                                );
                                toast(context, 'Project updated');
                                Nav.replace(context, 'project_details');
                              } else {
                                s.createProject(
                                  a.text.trim(),
                                  category,
                                  int.parse(b.text),
                                  c.text.trim(),
                                );
                                toast(context, 'Project published');
                                Nav.replace(context, 'my_projects');
                              }
                            }
                          },
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!isPost)
          TCard(
            color: Pal.lilac,
            child: Row(
              children: [
                const Icon(Icons.tips_and_updates_outlined, color: Pal.purple),
                const SizedBox(width: 12),
                Expanded(
                  child: secondary(
                    'Published content is saved to your account and visible to signed-in Talaash users.',
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class AuthEditor extends StatefulWidget {
  const AuthEditor({super.key, required this.mode});
  final String mode;
  @override
  State<AuthEditor> createState() => _AuthEditorState();
}

class _AuthEditorState extends State<AuthEditor> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController(),
      password = TextEditingController(),
      confirmPassword = TextEditingController(),
      fullName = TextEditingController(),
      institute = TextEditingController(),
      degree = TextEditingController(),
      roll = TextEditingController(),
      company = TextEditingController(),
      city = TextEditingController(),
      description = TextEditingController(),
      cgpa = TextEditingController(),
      skills = TextEditingController();
  String verificationMethod = StudentVerification.methodEmail;
  int semester = 1;
  String businessType = 'Startup';
  String industry = 'Technology';
  Uint8List? cardBytes;
  String? cardName;
  bool cardUploading = false;
  bool hidden = true;
  bool resetSent = false;
  int _resendCooldown = 0;
  int _resetCooldown = 0;
  Timer? _cooldownTimer;

  void _startCooldown({required bool resend}) {
    setState(() {
      if (resend) {
        _resendCooldown = 60;
      } else {
        _resetCooldown = 60;
      }
    });
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_resendCooldown > 0) _resendCooldown--;
        if (_resetCooldown > 0) _resetCooldown--;
      });
      if (_resendCooldown == 0 && _resetCooldown == 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    fullName.dispose();
    institute.dispose();
    degree.dispose();
    roll.dispose();
    company.dispose();
    city.dispose();
    description.dispose();
    cgpa.dispose();
    skills.dispose();
    super.dispose();
  }

  Future<void> submit(TalaashStore s) async {
    if (!form.currentState!.validate()) return;
    final vm = TalaashScope.auth(context);
    switch (widget.mode) {
      case 'sign_in':
        final user = await vm.signIn(email.text.trim(), password.text);
        if (!mounted) return;
        if (user == null) {
          toast(context, vm.error ?? 'Sign in failed');
          return;
        }
        if (user.name.isNotEmpty) s.name = user.name;
        s.email = email.text.trim();
        s.role = user.role;
        if (!user.emailVerified) {
          toast(
            context,
            'Please verify your email to continue. We can resend the link.',
          );
          Nav.go(context, 'email_verification');
          return;
        }
        s.login(email.text.trim(), user.role);
        final pending = await PendingDeepLink.consume();
        if (!mounted) return;
        if (pending != null) {
          Navigator.of(context).pushNamedAndRemoveUntil(
            '/${pending.routeName}',
            (route) => false,
            arguments: pending.argument,
          );
          break;
        }
        Nav.replace(
          context,
          user.role == 'client'
              ? 'client_home'
              : user.role == 'admin'
              ? 'admin_dashboard'
              : 'student_home',
        );
        break;
      case 'sign_up':
        final isStudent = s.role != 'client';
        final cardRoute =
            isStudent && verificationMethod == StudentVerification.methodCard;
        if (cardRoute && cardBytes == null) {
          toast(context, 'Please upload a photo of your student card.');
          return;
        }
        final profile = <String, dynamic>{
          if (isStudent) ...{
            'verificationMethod': verificationMethod,
            'verificationStatus': cardRoute ? 'pending' : 'none',
            // Short student form (both routes): university, degree,
            // semester, optional CGPA and skills.
            if (institute.text.trim().isNotEmpty)
              'university': institute.text.trim(),
            if (degree.text.trim().isNotEmpty) 'degree': degree.text.trim(),
            'semester': semester,
            if (Cgpa.parse(cgpa.text) != null) 'cgpa': Cgpa.parse(cgpa.text),
            if (skills.text.trim().isNotEmpty) 'skills': skills.text.trim(),
            if (cardRoute) 'rollNumber': roll.text.trim(),
          } else ...{
            'company': company.text.trim(),
            'businessType': businessType,
            'industry': industry,
            'city': city.text.trim(),
            'about': description.text.trim(),
          },
        };
        final ok = await vm.signUp(
          name: fullName.text.trim(),
          email: email.text.trim(),
          password: password.text,
          role: s.role,
          profile: profile,
        );
        if (!mounted) return;
        if (!ok) {
          toast(context, vm.error ?? 'Sign up failed');
          return;
        }
        if (cardRoute && cardBytes != null) {
          // Account exists first; now the card goes to private
          // Storage and only then is the account set pending with
          // its card path. On failure the half-made account is
          // rolled back (profile + Auth user + any card object),
          // so the student can simply sign up again instead of
          // being stuck pending with no card on file.
          setState(() => cardUploading = true);
          try {
            await s.submitStudentCardVerification(
              cardBytes: cardBytes!,
              cardFilename: cardName ?? 'student-card.jpg',
              institute: institute.text.trim(),
              degreeValue: degree.text.trim(),
              semesterValue: semester,
              roll: roll.text.trim(),
            );
          } catch (e) {
            final rolledBack = await vm.deleteAccount(password.text);
            if (!mounted) return;
            setState(() => cardUploading = false);
            toast(
              context,
              e is RollClaimTakenException
                  ? e.message
                  : rolledBack
                  ? 'Your student card could not be uploaded and your account was not created. Please try again.'
                  : 'Your account has been created. Please upload your student card again from your profile.',
            );
            if (rolledBack) return;
            Nav.go(context, 'email_verification');
            return;
          } finally {
            if (mounted) setState(() => cardUploading = false);
          }
          if (!mounted) return;
        }
        s.name = fullName.text.trim();
        s.email = email.text.trim();
        toast(context, 'Verification email sent. Please check your inbox.');
        Nav.go(context, 'email_verification');
        break;
      case 'email_verification':
        final ok = await vm.checkVerified();
        if (!mounted) return;
        if (ok) {
          s.signedIn = true;
          s.refresh();
          Nav.replace(
            context,
            !s.onboardingSeen
                ? 'onboarding'
                : s.role == 'client'
                ? 'client_home'
                : s.role == 'admin'
                ? 'admin_dashboard'
                : 'student_home',
          );
        } else {
          toast(
            context,
            'Email not verified yet. Check your inbox and spam folder.',
          );
        }
        break;
      default:
        final ok = await vm.sendReset(email.text.trim());
        if (!mounted) return;
        if (ok) {
          setState(() => resetSent = true);
          _startCooldown(resend: false);
        } else {
          toast(context, vm.error ?? 'Could not send reset link');
        }
    }
  }

  Future<void> socialSignIn(TalaashStore s, {required String provider}) async {
    final vm = TalaashScope.auth(context);
    final result = provider == 'google'
        ? await vm.signInWithGoogle()
        : provider == 'github'
        ? await vm.signInWithGitHub()
        : await vm.signInWithApple();
    if (!mounted) return;
    if (result == null) {
      toast(context, vm.error ?? 'Sign-in failed. Please try again.');
      return;
    }
    var user = result.user;
    var isNew = false;
    if (result.needsRole) {
      final role = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: Pal.bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'How will you use Talaash?',
            style: TextStyle(color: Pal.purple, fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.school_outlined,
                  color: Pal.olive,
                  size: 30,
                ),
                title: const Text(
                  'Student',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Showcase skills and find projects. Student accounts need a university email (.edu.pk) or student card verification.',
                ),
                onTap: () => Navigator.pop(dialogContext, 'student'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.business_center_outlined,
                  color: Pal.olive,
                  size: 30,
                ),
                title: const Text(
                  'Client',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Hire emerging talent for your ideas'),
                onTap: () => Navigator.pop(dialogContext, 'client'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (role == null) {
        await vm.signOut();
        if (mounted) toast(context, 'Sign-in cancelled.');
        return;
      }
      user = await vm.completeSocialSignUp(role);
      isNew = true;
      if (!mounted) return;
      if (user == null) {
        toast(
          context,
          vm.error ?? 'Could not finish sign-up. Please try again.',
        );
        return;
      }
    }
    final signedInUser = user!;
    if (signedInUser.name.isNotEmpty) s.name = signedInUser.name;
    s.email = signedInUser.email;
    s.role = signedInUser.role;
    s.login(signedInUser.email, signedInUser.role);
    Nav.replace(
      context,
      isNew
          ? 'onboarding'
          : signedInUser.role == 'client'
          ? 'client_home'
          : signedInUser.role == 'admin'
          ? 'admin_dashboard'
          : 'student_home',
    );
  }

  Widget socialButton({
    required String label,
    required Widget mark,
    required VoidCallback? onTap,
  }) => SizedBox(
    width: double.infinity,
    height: 52,
    child: OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: context.surfaceColor,
        foregroundColor: context.inkColor,
        side: BorderSide(color: context.lineColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          mark,
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final mode = widget.mode;
    final signup = mode == 'sign_up',
        signin = mode == 'sign_in',
        verify = mode == 'email_verification';
    final title = signin
        ? 'Welcome back'
        : signup
        ? 'Create your account'
        : verify
        ? 'Verify email'
        : 'Reset your password';
    final label = signin
        ? 'Sign in'
        : signup
        ? 'Continue'
        : verify
        ? 'I have verified my email'
        : 'Send reset instructions';
    return TPage(
      title: title,
      subtitle: signin
          ? 'Sign in to access your work and network.'
          : signup
          ? 'Choose your future with a student-first community.'
          : verify
          ? 'We sent a verification link to ${s.email}. Open the email, tap the link, then come back here and tap the button below. If you do not see it within a few minutes, check spam/promotions or resend below.'
          : 'Enter the email you signed up with and we will send you a reset link. Please also check your spam folder.',
      tag: 'TALAASH / ACCOUNT',
      nav: false,
      children: [
        if (signin || signup) ...[
          // Auth toggle: selected side fills navy, smooth slide.
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Pal.lilac,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                for (final (label, route, active) in [
                  ('Create account', 'sign_up', signup),
                  ('Log in', 'sign_in', signin),
                ])
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      decoration: BoxDecoration(
                        color: active ? Pal.purple : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: active
                            ? [
                                BoxShadow(
                                  color: Pal.purple.withValues(alpha: .32),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ]
                            : null,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: active
                              ? null
                              : () => Nav.replace(context, route),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 240),
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: active ? Colors.white : Pal.purple,
                              ),
                              child: Text(label, textAlign: TextAlign.center),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (resetSent) ...[
          TCard(
            color: Pal.lilac,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.mark_email_read_outlined,
                      color: Pal.tealDeep,
                      size: 26,
                    ),
                    const SizedBox(width: 11),
                    Expanded(child: tTitle('Reset link sent', size: 19)),
                  ],
                ),
                const SizedBox(height: 9),
                secondary(
                  'If an account exists for ${email.text.trim()}, a password reset link has been sent. Open the email, tap the link and choose a new password. If it does not arrive in a few minutes, check your spam folder, then tap Send again.',
                ),
                const SizedBox(height: 14),
                ListenableBuilder(
                  listenable: TalaashScope.auth(context),
                  builder: (context, _) => LoadingButton(
                    label: _resetCooldown > 0
                        ? 'Send again in ${_resetCooldown}s'
                        : 'Send reset link again',
                    icon: Icons.mark_email_unread_outlined,
                    outline: true,
                    busy: TalaashScope.auth(context).loading,
                    onTap: _resetCooldown > 0 ? null : () => submit(s),
                  ),
                ),
                const SizedBox(height: 10),
                TButton(
                  'Back to sign in',
                  icon: Icons.login_rounded,
                  onTap: () => Nav.go(context, 'sign_in'),
                ),
              ],
            ),
          ),
        ],
        if (!resetSent)
          TCard(
            child: Form(
              key: form,
              child: Column(
                children: [
                  if (signup) ...[
                    Row(
                      children: [
                        Chip(
                          avatar: Icon(
                            s.role == 'client'
                                ? Icons.business_center_outlined
                                : Icons.school_outlined,
                            size: 18,
                          ),
                          label: Text(
                            s.role == 'client'
                                ? 'Signing up as Client'
                                : 'Signing up as Student',
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () => Nav.go(context, 'role_selection'),
                          child: const Text('Change role'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (signup)
                    TInput(
                      'Full name',
                      controller: fullName,
                      maxLength: Limits.name,
                      validator: (v) {
                        final text = (v ?? '').trim();
                        if (text.length < 2) {
                          return 'Enter your full name';
                        }
                        if (!RegExp(
                          r"^[A-Za-z][A-Za-z .'-]*$",
                        ).hasMatch(text)) {
                          return 'Use letters only for your name';
                        }
                        return null;
                      },
                      icon: Icons.person_outline,
                      hint: 'Your full name',
                    ),
                  if (signup && s.role != 'client') ...[
                    const Text(
                      'Student verification',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 9,
                      children: [
                        ChoiceChip(
                          label: const Text('University email'),
                          selected:
                              verificationMethod ==
                              StudentVerification.methodEmail,
                          onSelected: (_) => setState(
                            () => verificationMethod =
                                StudentVerification.methodEmail,
                          ),
                        ),
                        ChoiceChip(
                          label: const Text('Student card'),
                          selected:
                              verificationMethod ==
                              StudentVerification.methodCard,
                          onSelected: (_) => setState(
                            () => verificationMethod =
                                StudentVerification.methodCard,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Short student form for both routes. Institute and
                    // degree are required only on the student-card route.
                    PakistanUniversityField(
                      controller: institute,
                      label:
                          verificationMethod == StudentVerification.methodCard
                          ? 'Institute'
                          : 'University (optional)',
                      validator:
                          verificationMethod == StudentVerification.methodCard
                          ? requiredText
                          : null,
                    ),
                    TInput(
                      verificationMethod == StudentVerification.methodCard
                          ? 'Degree'
                          : 'Degree (optional)',
                      controller: degree,
                      maxLength: Limits.degree,
                      validator:
                          verificationMethod == StudentVerification.methodCard
                          ? requiredText
                          : null,
                      icon: Icons.school_outlined,
                      hint: 'BS Computer Science',
                    ),
                    const Text(
                      'Semester',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      initialValue: semester,
                      items: [
                        for (var i = 1; i <= 12; i++)
                          DropdownMenuItem(
                            value: i,
                            child: Text('Semester $i'),
                          ),
                      ],
                      onChanged: (v) =>
                          setState(() => semester = v ?? semester),
                    ),
                    const SizedBox(height: 15),
                    TInput(
                      'CGPA (optional)',
                      controller: cgpa,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      icon: Icons.grade_outlined,
                      hint: '3.50',
                      helper: 'Between 0 and 4. Leave blank to not share it.',
                      validator: Cgpa.validate,
                    ),
                    TInput(
                      'Skills (optional)',
                      controller: skills,
                      icon: Icons.bolt_outlined,
                      hint: 'Flutter, AI, Python',
                      helper:
                          'Separate skills with commas (max 15). Used for gig matching.',
                      validator: Skills.validate,
                    ),
                    if (verificationMethod ==
                        StudentVerification.methodCard) ...[
                      secondary(
                        'Upload a photo of your student card. Your account will be activated after verification.',
                      ),
                      const SizedBox(height: 12),
                      TInput(
                        'Roll number',
                        controller: roll,
                        maxLength: Limits.rollNumber,
                        validator: StudentVerification.rollNumber,
                        icon: Icons.badge_outlined,
                        hint: 'FA24-BSE-105',
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: cardUploading
                              ? null
                              : () async {
                                  final file = await pickPhoto(
                                    source: ImageSource.gallery,
                                    maxWidth: 1600,
                                    imageQuality: 85,
                                  );
                                  if (file == null) return;
                                  final size = await file.length();
                                  if (!mounted) return;
                                  if (size > 5 * 1024 * 1024) {
                                    toast(
                                      context,
                                      'Choose an image smaller than 5 MB',
                                    );
                                    return;
                                  }
                                  final bytes = await file.readAsBytes();
                                  if (!mounted) return;
                                  setState(() {
                                    cardBytes = bytes;
                                    cardName = file.name;
                                  });
                                },
                          icon: const Icon(Icons.badge_outlined),
                          label: Text(
                            cardName == null
                                ? 'Upload a photo of your student card'
                                : 'Card selected: $cardName',
                          ),
                        ),
                      ),
                      if (cardBytes != null) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(
                            cardBytes!,
                            height: 170,
                            width: double.infinity,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                    ],
                  ],
                  if (signup && s.role == 'client') ...[
                    TInput(
                      'Company / startup name',
                      controller: company,
                      maxLength: Limits.company,
                      validator: requiredText,
                      icon: Icons.business_outlined,
                      hint: 'Your company or startup',
                    ),
                    const Text(
                      'Business type',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: businessType,
                      items: [
                        for (final v in businessTypes)
                          DropdownMenuItem(value: v, child: Text(v)),
                      ],
                      onChanged: (v) =>
                          setState(() => businessType = v ?? businessType),
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      'Industry',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: industry,
                      items: [
                        for (final v in industries)
                          DropdownMenuItem(value: v, child: Text(v)),
                      ],
                      onChanged: (v) =>
                          setState(() => industry = v ?? industry),
                    ),
                    const SizedBox(height: 15),
                    TInput(
                      'City',
                      controller: city,
                      maxLength: Limits.city,
                      icon: Icons.location_city_outlined,
                      hint: 'Your city',
                    ),
                    TInput(
                      'Short description',
                      controller: description,
                      maxLength: Limits.bio,
                      maxLines: 3,
                      hint: 'What does your business do?',
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: () => setState(() {
                          description.text = templateDescription(
                            role: 'client',
                            company: company.text,
                            businessType: businessType,
                            industry: industry,
                            city: city.text,
                          );
                        }),
                        icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                        label: const Text('Suggest with AI (template)'),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (!verify)
                    TInput(
                      'Email address',
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      icon: Icons.mail_outline_rounded,
                      hint: 'you@example.com',
                      maxLength: Limits.email,
                      helper:
                          signup &&
                              s.role == 'student' &&
                              verificationMethod ==
                                  StudentVerification.methodEmail
                          ? 'Students must register with their university email (.edu.pk)'
                          : null,
                      validator: (v) {
                        final text = (v ?? '').trim();
                        final error = EmailValidation.validate(text);
                        if (error != null) return error;
                        if (signup &&
                            !AccessConfig.canRegisterAs(
                              s.role,
                              text,
                              verificationMethod: verificationMethod,
                            )) {
                          return AccessConfig.studentEmailError;
                        }
                        return null;
                      },
                    ),
                  if (signin || signup)
                    TInput(
                      'Password',
                      hint: signup ? 'Minimum 8 characters' : 'Your password',
                      icon: Icons.lock_outline_rounded,
                      controller: password,
                      obscure: hidden,
                      maxLength: Limits.password,
                      validator: (v) {
                        if ((v ?? '').isEmpty) return 'Enter your password';
                        if (signup && (v ?? '').length < 8) {
                          return 'Password must have 8+ characters';
                        }
                        return null;
                      },
                    ),
                  if (signup)
                    TInput(
                      'Confirm password',
                      icon: Icons.lock_outline_rounded,
                      hint: 'Repeat your password',
                      controller: confirmPassword,
                      obscure: hidden,
                      validator: (v) =>
                          v == password.text ? null : 'Passwords do not match',
                    ),
                  if (signin || signup)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => setState(() => hidden = !hidden),
                        icon: Icon(
                          hidden
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        label: Text(hidden ? 'Show password' : 'Hide password'),
                      ),
                    ),
                  const SizedBox(height: 7),
                  ListenableBuilder(
                    listenable: TalaashScope.auth(context),
                    builder: (context, _) => LoadingButton(
                      label: label,
                      busy: TalaashScope.auth(context).loading,
                      onTap: () => submit(s),
                    ),
                  ),
                  if (verify) ...[
                    const SizedBox(height: 8),
                    ListenableBuilder(
                      listenable: TalaashScope.auth(context),
                      builder: (context, _) => LoadingButton(
                        label: _resendCooldown > 0
                            ? 'Resend available in ${_resendCooldown}s'
                            : 'Resend verification email',
                        icon: Icons.mark_email_unread_outlined,
                        outline: true,
                        busy: TalaashScope.auth(context).loading,
                        onTap: _resendCooldown > 0
                            ? null
                            : () async {
                                final vm = TalaashScope.auth(context);
                                final ok = await vm.resendVerification();
                                if (!mounted) return;
                                if (ok) _startCooldown(resend: true);
                                toast(
                                  context,
                                  ok
                                      ? 'Verification email sent again.'
                                      : (vm.error ??
                                            'Could not resend the email'),
                                );
                              },
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        final vm = TalaashScope.auth(context);
                        await vm.signOut();
                        if (!mounted) return;
                        s.signedIn = false;
                        s.refresh();
                        Nav.replace(context, 'sign_in');
                      },
                      icon: const Icon(Icons.swap_horiz_rounded),
                      label: const Text('Sign out / use a different account'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        if (signin || signup) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: Divider(color: context.lineColor)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'or continue with',
                  style: TextStyle(color: context.mutedColor, fontSize: 13),
                ),
              ),
              Expanded(child: Divider(color: context.lineColor)),
            ],
          ),
          const SizedBox(height: 16),
          ListenableBuilder(
            listenable: TalaashScope.auth(context),
            builder: (context, _) {
              final busy = TalaashScope.auth(context).loading;
              return Column(
                children: [
                  socialButton(
                    label: 'Continue with Google',
                    mark: const Text(
                      'G',
                      style: TextStyle(
                        color: Color(0xFF4285F4),
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onTap: busy
                        ? null
                        : () => socialSignIn(s, provider: 'google'),
                  ),
                  const SizedBox(height: 12),
                  socialButton(
                    label: 'Continue with GitHub',
                    mark: Icon(
                      Icons.code_rounded,
                      color: context.inkColor,
                      size: 24,
                    ),
                    onTap: busy
                        ? null
                        : () => socialSignIn(s, provider: 'github'),
                  ),
                  const SizedBox(height: 12),
                  socialButton(
                    label: 'Continue with Apple',
                    mark: Icon(Icons.apple, color: context.inkColor, size: 24),
                    onTap: busy
                        ? null
                        : () => socialSignIn(s, provider: 'apple'),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
        ],
        if (signin) ...[
          TextButton(
            onPressed: () => Nav.go(context, 'forgot_password'),
            child: const Text('Forgot password?'),
          ),
          TextButton(
            onPressed: () => Nav.go(context, 'sign_up'),
            child: const Text('New here? Create an account'),
          ),
        ],
        if (signup)
          TextButton(
            onPressed: () => Nav.go(context, 'sign_in'),
            child: const Text('Already registered? Sign in'),
          ),
      ],
    );
  }
}
