import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../core/utils.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../data/opportunity_repository.dart';
import '../../student/domain/linkedin_profile.dart'
    show opportunityMatchesPrefs;
import '../domain/opportunity.dart';
import 'opportunity_widgets.dart';

/// Student-facing opportunities: only admin-approved, unexpired
/// listings (expired ones auto-hide). Eligibility is shown on every
/// card and checked again on the detail screen before applying.
class OpportunitiesPage extends StatefulWidget {
  const OpportunitiesPage({super.key});
  @override
  State<OpportunitiesPage> createState() => _OpportunitiesPageState();
}

class _OpportunitiesPageState extends State<OpportunitiesPage> {
  String _type = 'all';
  String _tab = 'recommended'; // recommended | tracker | all
  bool _eligibleOnly = false;
  final _cityFilter = TextEditingController();
  final _repo = OpportunityRepository();

  @override
  // Releases the filter controller when this page leaves the tree; skipping
  // disposal can retain its resources across repeated visits.
  void dispose() {
    _cityFilter.dispose();
    super.dispose();
  }

  // Opens details for the selected listing so eligibility and application
  // rules can be checked there; bypassing details can skip those safeguards.
  void _open(Opportunity o) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => OpportunityDetailPage(opportunity: o),
    ),
  );

  Widget _card(TalaashStore s, Opportunity o, {bool dismissible = false}) {
    final saved = s.savedOpportunityIds.contains(o.id);
    return OpportunityCard(
      opportunity: o,
      onTap: () => _open(o),
      footer: Row(
        children: [
          TextButton.icon(
            onPressed: () => s.toggleSaveOpportunity(o.id),
            icon: Icon(
              saved ? Icons.bookmark : Icons.bookmark_border,
              size: 18,
            ),
            label: Text(saved ? 'Saved' : 'Save'),
          ),
          if (dismissible)
            TextButton.icon(
              onPressed: () => s.dismissOpportunity(o.id),
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text('Dismiss'),
            ),
        ],
      ),
    );
  }

  // Lets users save recommendation criteria for filtering and alerts; without
  // this section, recommendations cannot reflect their stated preferences.
  Widget _preferencesCard(TalaashStore s) {
    final cityController = TextEditingController(text: s.oppPreferredCity);
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          tTitle('Job preferences', size: 18),
          const SizedBox(height: 4),
          secondary(
            'Recommended listings match these preferences and your eligibility.',
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final entry in const [
                ('scholarship', 'Scholarships'),
                ('internship', 'Internships'),
                ('job', 'Jobs'),
                ('gig', 'Gigs'),
              ])
                FilterChip(
                  label: Text(entry.$2),
                  selected: s.oppPreferredTypes.contains(entry.$1),
                  onSelected: (selected) {
                    final types = [...s.oppPreferredTypes];
                    selected ? types.add(entry.$1) : types.remove(entry.$1);
                    s.setOpportunityPrefs(
                      types: types,
                      city: s.oppPreferredCity,
                      alerts: s.oppAlerts,
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: cityController,
                  decoration: const InputDecoration(
                    labelText: 'Preferred city (optional)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onSubmitted: (v) => s.setOpportunityPrefs(
                    types: s.oppPreferredTypes,
                    city: v,
                    alerts: s.oppAlerts,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () => s.setOpportunityPrefs(
                  types: s.oppPreferredTypes,
                  city: cityController.text,
                  alerts: s.oppAlerts,
                ),
                child: const Text('Save'),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Opportunity alerts'),
            subtitle: const Text(
              'Get notified about new listings matching your preferences',
            ),
            value: s.oppAlerts,
            onChanged: (v) => s.setOpportunityPrefs(
              types: s.oppPreferredTypes,
              city: s.oppPreferredCity,
              alerts: v,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TPage(
      title: 'Opportunities',
      subtitle:
          'Verified scholarships, internships, jobs and gigs. '
          'Every listing is approved by the Talaash team first.',
      tag: 'TALAASH / OPPORTUNITIES',
      children: [
        neverPayBanner(),
        Wrap(
          spacing: 9,
          children: [
            for (final entry in const [
              ('recommended', 'Recommended'),
              ('tracker', 'My tracker'),
              ('all', 'All opportunities'),
            ])
              ChoiceChip(
                label: Text(entry.$2),
                selected: _tab == entry.$1,
                onSelected: (_) => setState(() => _tab = entry.$1),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (_tab == 'recommended') _preferencesCard(s),
        if (_tab == 'all') ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in const [
                ('all', 'All'),
                ('scholarship', 'Scholarships'),
                ('internship', 'Internships'),
                ('job', 'Jobs'),
                ('gig', 'Gigs'),
              ])
                ChoiceChip(
                  label: Text(entry.$2),
                  selected: _type == entry.$1,
                  onSelected: (_) => setState(() => _type = entry.$1),
                ),
              FilterChip(
                label: const Text('Eligible for me'),
                selected: _eligibleOnly,
                onSelected: (v) => setState(() => _eligibleOnly = v),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _cityFilter,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.place_outlined),
              hintText: 'Filter by city',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
        ],
        StreamBuilder<List<Opportunity>>(
          stream: _repo.watchApproved(),
          builder: (context, snapshot) {
            final profile = (
              gender: s.gender,
              province: s.province,
              city: s.city,
              cgpa: s.cgpa,
              degree: s.degree,
              semester: s.semester,
            );
            // For you first: field, semester and university matches
            // rank above the rest; deadline breaks ties.
            final all = personalizedOpportunities(
              snapshot.data ?? const [],
              DateTime.now(),
              profile,
              (
                university: s.university,
                degree: s.degree,
                semester: s.semester,
                city: s.city,
                province: s.province,
                skills: s.skills
                    .split(',')
                    .map((x) => x.trim())
                    .where((x) => x.isNotEmpty)
                    .toList(),
              ),
            );
            final recommended = all
                // Excludes dismissed, preference-mismatched, and ineligible
                // listings; dropping these filters can recommend unsuitable posts.
                .where((o) => !s.dismissedOpportunities.contains(o.id))
                .where(
                  (o) => opportunityMatchesPrefs(
                    type: o.type,
                    city: o.city,
                    preferredTypes: s.oppPreferredTypes,
                    preferredCity: s.oppPreferredCity,
                  ),
                )
                .where((o) => eligibilityBlockers(o, profile).isEmpty)
                .toList();
            final saved = all
                .where((o) => s.savedOpportunityIds.contains(o.id))
                .toList();
            final appliedIds = {
              for (final a in s.applications)
                if (a.targetType == 'opportunity' && a.applicantId == s.uid)
                  a.projectId,
            };
            final applied = all
                .where((o) => appliedIds.contains(stableIntId(o.id)))
                .toList();
            final cityQ = _cityFilter.text.trim().toLowerCase();
            final visible = all
                .where((o) => _type == 'all' || o.type == _type)
                .where(
                  (o) =>
                      cityQ.isEmpty ||
                      o.city.toLowerCase().contains(cityQ) ||
                      o.province.toLowerCase().contains(cityQ),
                )
                .where(
                  (o) =>
                      !_eligibleOnly ||
                      eligibilityBlockers(o, profile).isEmpty,
                )
                .toList();
            final List<Widget> body = switch (_tab) {
              'tracker' => [
                sectionHeader('Saved (${saved.length})'),
                if (saved.isEmpty)
                  TCard(
                    child: secondary(
                      'Save an opportunity and it will wait for you here.',
                    ),
                  )
                else
                  for (final o in saved) _card(s, o),
                sectionHeader('Applied (${applied.length})'),
                if (applied.isEmpty)
                  TCard(
                    child: secondary(
                      'Applications you submit will be tracked here.',
                    ),
                  )
                else
                  for (final o in applied) _card(s, o),
              ],
              'all' => [
                if (visible.isEmpty)
                  TCard(
                    child: secondary(
                      'No opportunities match these filters.',
                    ),
                  )
                else
                  for (final o in visible) _card(s, o, dismissible: true),
              ],
              _ => [
                if (recommended.isEmpty)
                  TCard(
                    child: secondary(
                      'No recommendations yet. Set your preferences above, or browse All opportunities — eligible listings matching your preferences appear here.',
                    ),
                  )
                else
                  for (final o in recommended)
                    _card(s, o, dismissible: true),
              ],
            };
            return opportunityStreamBody<List<Opportunity>>(
              snapshot: snapshot,
              emptyMessage:
                  'No open opportunities right now. New verified '
                  'listings appear here after admin approval — '
                  'check back soon.',
              isEmpty: (_) => all.isEmpty && _tab != 'tracker',
              children: (_) => body,
            );
          },
        ),
      ],
    );
  }
}

/// One opportunity: full detail, eligibility verdict for MY profile
/// before applying, in-app apply (profile = CV), optional external
/// link as a secondary action, and a report button.
class OpportunityDetailPage extends StatefulWidget {
  const OpportunityDetailPage({super.key, required this.opportunity});
  final Opportunity opportunity;
  @override
  State<OpportunityDetailPage> createState() => _OpportunityDetailPageState();
}

class _OpportunityDetailPageState extends State<OpportunityDetailPage> {
  final _repo = OpportunityRepository();
  bool _applying = false;
  bool _appliedNow = false;

  EligibilityProfile _profileOf(TalaashStore s) => (
    gender: s.gender,
    province: s.province,
    city: s.city,
    cgpa: s.cgpa,
    degree: s.degree,
    semester: s.semester,
  );

  // Confirms identity/verification and submits the profile as the application
  // CV; skipping these checks can accept invalid or duplicate applications.
  Future<void> _apply(Opportunity o) async {
    final s = TalaashScope.of(context);
    if (s.uid == null) {
      toast(context, 'Please sign in again to apply.');
      return;
    }
    if (!s.canInteract) {
      toast(context, s.verificationBanner);
      return;
    }
    final noteController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apply with your profile?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your Talaash profile is your CV for this '
                'application. This is what the organization sees:',
              ),
              const SizedBox(height: 10),
              Text(
                s.myCvText(),
                style: const TextStyle(fontSize: 13.5, height: 1.5),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: noteController,
                maxLines: 3,
                maxLength: 400,
                decoration: const InputDecoration(
                  labelText: 'Short note (optional)',
                  hintText: 'Why are you a good fit?',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Submit application'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _applying = true);
    try {
      await _repo.apply(
        opportunity: o,
        applicantId: s.uid!,
        applicantName: s.name,
        cvText: s.myCvText(note: noteController.text.trim()),
        cv: s.myCvSnapshot(),
      );
      if (!mounted) return;
      setState(() => _appliedNow = true);
      toast(context, 'Application submitted. Track it in My applications.');
    } catch (_) {
      if (!mounted) return;
      toast(
        context,
        'Application could not be submitted. You may have already '
        'applied, or the deadline has passed.',
      );
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  Future<void> _report(Opportunity o) async {
    final s = TalaashScope.of(context);
    if (s.uid == null) {
      toast(context, 'Please sign in again to report.');
      return;
    }
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report this opportunity'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tell the Talaash team what looks wrong — for example '
              'being asked to pay, a fake organization, or a dead '
              'link. Admins can remove the listing and ban the poster.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Reason',
                hintText: 'They asked me to pay PKR 5,000 to apply',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send report'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (controller.text.trim().length < 5) {
      toast(context, 'Please write a short reason for the report.');
      return;
    }
    try {
      await _repo.reportOpportunity(
        reporterId: s.uid!,
        opportunity: o,
        reason: controller.text.trim(),
      );
      if (mounted) {
        toast(context, 'Report sent. Our team will review this listing.');
      }
    } catch (_) {
      if (mounted) toast(context, 'Report could not be sent. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return StreamBuilder<Opportunity?>(
      stream: _repo.watchOne(widget.opportunity.id),
      initialData: widget.opportunity,
      builder: (context, snapshot) {
        final o = snapshot.data ?? widget.opportunity;
        final now = DateTime.now();
        final expired = o.isExpiredAt(now);
        final eligibility = eligibilitySummary(o);
        final blockers = eligibilityBlockers(o, _profileOf(s));
        final alreadyApplied =
            _appliedNow ||
            s.applications.any(
              (a) =>
                  a.targetType == 'opportunity' &&
                  a.applicantId == s.uid &&
                  a.status != 'Rejected' &&
                  a.status != 'Withdrawn' &&
                  a.projectId == stableIntId(o.id),
            );
        final isMine = o.ownerId == s.uid;
        final saved = s.savedOpportunityIds.contains(o.id);
        final canApply =
            !expired &&
            o.status == 'approved' &&
            !isMine &&
            s.role == 'student' &&
            !alreadyApplied;
        return TPage(
          title: o.title,
          stickyBar: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              border: Border(
                top: BorderSide(color: context.lineColor),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => s.toggleSaveOpportunity(o.id),
                      icon: Icon(
                        saved ? Icons.bookmark : Icons.bookmark_border,
                      ),
                      label: Text(saved ? 'Saved' : 'Save'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: !canApply || _applying
                          ? null
                          : () {
                              if (blockers.isNotEmpty) {
                                toast(context, blockers.first);
                                return;
                              }
                              _apply(o);
                            },
                      child: Text(
                        alreadyApplied
                            ? 'Applied'
                            : expired
                            ? 'Expired'
                            : 'Apply',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          subtitle: [
            o.organization,
            if (o.locationLabel.isNotEmpty) o.locationLabel,
          ].join(' · '),
          tag: 'OPPORTUNITY / ${opportunityTypeLabel(o.type).toUpperCase()}',
          children: [
            neverPayBanner(),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: opportunityBadges(o, showCount: true),
            ),
            const SizedBox(height: 16),
            TCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  secondary(
                    'Deadline: ${formatDeadline(o.deadline)}'
                    '${expired ? ' — this opportunity has expired.' : ' (${deadlineCountdown(o.deadline, now)})'}',
                  ),
                  if (o.verifiedAt != null) ...[
                    const SizedBox(height: 6),
                    secondary(
                      'Verified by the Talaash team on '
                      '${formatDeadline(o.verifiedAt!)}.',
                    ),
                  ],
                  if (o.sourceUrl.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () => launchUrl(
                        Uri.parse(o.sourceUrl),
                        mode: LaunchMode.externalApplication,
                      ),
                      child: const Text(
                        'View the original source',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  secondary(o.description),
                  if (o.fee > 0) ...[
                    const SizedBox(height: 12),
                    Text(
                      'The poster mentions a fee of PKR ${o.fee}. '
                      'Never pay to apply for an internship or '
                      'scholarship — report this listing if anyone '
                      'demands money.',
                      style: const TextStyle(
                        color: Color(0xFFB3261E),
                        fontWeight: FontWeight.w700,
                        height: 1.45,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            sectionHeader('Eligibility'),
            TCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (eligibility.isEmpty)
                    secondary('Open to all students.')
                  else
                    for (final line in eligibility)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.check_circle_outline,
                              size: 18,
                              color: Color(0xFF00897B),
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: secondary(line)),
                          ],
                        ),
                      ),
                  if (blockers.isNotEmpty && !expired && !isMine) ...[
                    const SizedBox(height: 8),
                    for (final reason in blockers)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.block_outlined,
                              size: 18,
                              color: Color(0xFFB3261E),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                reason,
                                style: const TextStyle(
                                  color: Color(0xFFB3261E),
                                  fontWeight: FontWeight.w600,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 6),
                    TButton(
                      'Update my profile',
                      outline: true,
                      icon: Icons.person_outline,
                      onTap: () => Nav.go(context, 'edit_profile'),
                    ),
                  ],
                ],
              ),
            ),
            if (expired)
              TCard(
                child: secondary(
                  'This opportunity expired on '
                  '${formatDeadline(o.deadline)} and no longer '
                  'accepts applications.',
                ),
              )
            else if (o.status != 'approved')
              TCard(
                child: secondary(
                  o.status == 'pending'
                      ? 'This listing is waiting for admin approval '
                            'and is not public yet.'
                      : 'This listing is not open for applications.',
                ),
              )
            else if (isMine)
              TCard(
                child: secondary(
                  'This is your listing. Applications and their '
                  'status are in My opportunities.',
                ),
              )
            else if (s.role != 'student')
              TCard(
                child: secondary(
                  'Only student accounts can apply to '
                  'opportunities.',
                ),
              )
            else if (alreadyApplied)
              TCard(
                child: secondary(
                  'You have already applied. Track the status in '
                  'My applications.',
                ),
              )
            else ...[
              TButton(
                blockers.isEmpty
                    ? 'Apply now — profile is your CV'
                    : 'You are not eligible to apply',
                icon: Icons.send_outlined,
                onTap: () {
                  if (_applying) return;
                  if (blockers.isNotEmpty) {
                    toast(context, blockers.first);
                    return;
                  }
                  _apply(o);
                },
              ),
              const SizedBox(height: 10),
              secondary(
                'Applying inside Talaash is free and your profile '
                'works as your CV — no separate form or fee.',
              ),
            ],
            if (o.externalUrl.isNotEmpty && !expired) ...[
              const SizedBox(height: 14),
              TButton(
                'Official website (optional)',
                outline: true,
                icon: Icons.open_in_new_outlined,
                onTap: () => launchUrl(
                  Uri.parse(o.externalUrl),
                  mode: LaunchMode.externalApplication,
                ),
              ),
              const SizedBox(height: 8),
              secondary(
                'Optional: the organization also accepts applications '
                'on its own website. Applying here on Talaash is '
                'enough — never pay on any website to apply.',
              ),
            ],
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _report(o),
                icon: const Icon(Icons.flag_outlined, size: 18),
                label: const Text('Report this opportunity'),
              ),
            ),
          ],
        );
      },
    );
  }
}
