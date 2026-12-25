import 'package:flutter/material.dart';

import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../data/opportunity_repository.dart';
import '../domain/opportunity.dart';
import 'opportunity_widgets.dart';

/// Post an opportunity. Two modes share one form:
/// - company: the listing is created `pending` and stays invisible
///   until an admin approves it;
/// - admin: a real verified opportunity added manually with its
///   source link, public immediately with a verified date.
/// Deadline is required in both; a fee on an internship/scholarship
/// is rejected here, in the repository and in firestore.rules.
class OpportunityFormPage extends StatefulWidget {
  const OpportunityFormPage({super.key, this.adminMode = false});
  final bool adminMode;
  @override
  State<OpportunityFormPage> createState() => _OpportunityFormPageState();
}

class _OpportunityFormPageState extends State<OpportunityFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _repo = OpportunityRepository();
  final _title = TextEditingController();
  final _organization = TextEditingController();
  final _description = TextEditingController();
  final _city = TextEditingController();
  final _fee = TextEditingController(text: '0');
  final _externalUrl = TextEditingController();
  final _sourceUrl = TextEditingController();
  final _eligibilityCity = TextEditingController();
  final _minCgpa = TextEditingController();
  final _degrees = TextEditingController();
  String _type = 'internship';
  String _province = '';
  String _eligibilityGender = 'all';
  String _eligibilityProvince = '';
  int _minSemester = 0;
  int _maxSemester = 0;
  DateTime? _deadline;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [
      _title,
      _organization,
      _description,
      _city,
      _fee,
      _externalUrl,
      _sourceUrl,
      _eligibilityCity,
      _minCgpa,
      _degrees,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _dropdown({
    required String label,
    required String value,
    required List<(String, String)> items,
    required ValueChanged<String> onChanged,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          items: [
            for (final item in items)
              DropdownMenuItem(value: item.$1, child: Text(item.$2)),
          ],
          onChanged: (v) => onChanged(v ?? value),
        ),
      ],
    ),
  );

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline ?? now.add(const Duration(days: 14)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
      helpText: 'Application deadline (required)',
    );
    if (picked == null) return;
    setState(() {
      // Applications stay open through the whole deadline day.
      _deadline = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
    });
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final s = TalaashScope.of(context);
    if (s.uid == null) {
      toast(context, 'Please sign in again.');
      return;
    }
    if (_deadline == null) {
      toast(context, 'A deadline is required — pick the last apply date.');
      return;
    }
    final fee = int.tryParse(_fee.text.trim()) ?? -1;
    final minCgpa = _minCgpa.text.trim().isEmpty
        ? null
        : double.tryParse(_minCgpa.text.trim());
    if (_minCgpa.text.trim().isNotEmpty && minCgpa == null) {
      toast(context, 'Minimum CGPA must be a number between 0 and 4.');
      return;
    }
    final error = validateOpportunity(
      type: _type,
      title: _title.text,
      organization: _organization.text,
      description: _description.text,
      deadline: _deadline,
      fee: fee,
      externalUrl: _externalUrl.text,
      sourceUrl: _sourceUrl.text,
      adminVerified: widget.adminMode,
      eligibilityGender: _eligibilityGender,
      eligibilityProvince: _eligibilityProvince,
      minCgpa: minCgpa,
      minSemester: _minSemester,
      maxSemester: _maxSemester,
    );
    if (error != null) {
      toast(context, error);
      return;
    }
    final degrees = _degrees.text
        .split(',')
        .map((d) => d.trim())
        .where((d) => d.isNotEmpty)
        .toList();
    setState(() => _saving = true);
    try {
      if (widget.adminMode) {
        await _repo.createAdminVerifiedOpportunity(
          type: _type,
          title: _title.text,
          organization: _organization.text,
          description: _description.text,
          deadline: _deadline!,
          adminId: s.uid!,
          adminName: s.name,
          sourceUrl: _sourceUrl.text,
          city: _city.text,
          province: _province,
          fee: fee,
          externalUrl: _externalUrl.text,
          eligibilityGender: _eligibilityGender,
          eligibilityProvince: _eligibilityProvince,
          eligibilityCity: _eligibilityCity.text,
          minCgpa: minCgpa,
          eligibleDegrees: degrees,
          minSemester: _minSemester,
          maxSemester: _maxSemester,
        );
      } else {
        await _repo.createCompanyOpportunity(
          type: _type,
          title: _title.text,
          organization: _organization.text,
          description: _description.text,
          deadline: _deadline!,
          ownerId: s.uid!,
          ownerName: s.companyDisplayNameValue,
          city: _city.text,
          province: _province,
          fee: fee,
          externalUrl: _externalUrl.text,
          sourceUrl: _sourceUrl.text,
          eligibilityGender: _eligibilityGender,
          eligibilityProvince: _eligibilityProvince,
          eligibilityCity: _eligibilityCity.text,
          minCgpa: minCgpa,
          eligibleDegrees: degrees,
          minSemester: _minSemester,
          maxSemester: _maxSemester,
        );
      }
      if (!mounted) return;
      toast(
        context,
        widget.adminMode
            ? 'Verified opportunity published.'
            : 'Submitted for admin approval. It becomes public '
                  'after the Talaash team approves it.',
      );
      Navigator.of(context).pop();
    } on StateError catch (e) {
      if (mounted) toast(context, e.message);
    } catch (_) {
      if (mounted) {
        toast(
          context,
          'Opportunity could not be saved. Check the details and '
          'your connection, then try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    if (_organization.text.isEmpty && !widget.adminMode) {
      _organization.text = s.companyDisplayNameValue;
    }
    return TPage(
      title: widget.adminMode
          ? 'Add verified opportunity'
          : 'Post an opportunity',
      subtitle: widget.adminMode
          ? 'Add a real opportunity you verified from its source. '
                'It publishes immediately with today as the verified date.'
          : 'Scholarship, internship, job or gig. An admin reviews '
                'every listing before students can see it.',
      tag: widget.adminMode ? 'ADMIN / OPPORTUNITIES' : 'COMPANY / POST',
      children: [
        neverPayBanner(),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _dropdown(
                label: 'Type',
                value: _type,
                items: [
                  for (final t in opportunityTypes)
                    (t, opportunityTypeLabel(t)),
                ],
                onChanged: (v) => setState(() => _type = v),
              ),
              TInput(
                'Title',
                controller: _title,
                maxLength: 120,
                icon: Icons.title_rounded,
                hint: 'Summer Flutter Internship 2027',
                validator: (v) => (v ?? '').trim().length < 5
                    ? 'Title must have at least 5 characters'
                    : null,
              ),
              TInput(
                'Organization',
                controller: _organization,
                maxLength: 120,
                icon: Icons.business_outlined,
                hint: 'Organization offering this opportunity',
                validator: (v) => (v ?? '').trim().length < 2
                    ? 'Organization is required'
                    : null,
              ),
              TInput(
                'Description',
                controller: _description,
                maxLines: 5,
                maxLength: 3000,
                icon: Icons.description_outlined,
                hint:
                    'What it is, who it is for, what the selected '
                    'student gets, and how selection works.',
                validator: (v) => (v ?? '').trim().length < 20
                    ? 'Description must have at least 20 characters'
                    : null,
              ),
              const Text(
                'Application deadline (required)',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickDeadline,
                icon: const Icon(Icons.event_outlined),
                label: Text(
                  _deadline == null
                      ? 'Pick the last date to apply'
                      : 'Deadline: ${formatDeadline(_deadline!)} '
                            '(${deadlineCountdown(_deadline!, DateTime.now())})',
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  alignment: Alignment.centerLeft,
                ),
              ),
              const SizedBox(height: 6),
              secondary(
                'After this date the listing hides itself from '
                'students automatically.',
              ),
              const SizedBox(height: 18),
              TInput(
                'City (optional)',
                controller: _city,
                maxLength: 60,
                icon: Icons.location_city_outlined,
                hint: 'Lahore, or Remote',
              ),
              _dropdown(
                label: 'Province (optional)',
                value: _province,
                items: [
                  ('', 'Not specified'),
                  for (final p in pakistanProvinces) (p, p),
                ],
                onChanged: (v) => setState(() => _province = v),
              ),
              TInput(
                'Fee charged to applicants (PKR)',
                controller: _fee,
                keyboardType: TextInputType.number,
                icon: Icons.money_off_outlined,
                hint: '0',
                helper:
                    'Must be 0 for internships and scholarships — '
                    'charging applicants is not allowed on Talaash.',
                validator: (v) {
                  final fee = int.tryParse((v ?? '').trim());
                  if (fee == null || fee < 0) return 'Enter 0 or more';
                  if ((_type == 'internship' || _type == 'scholarship') &&
                      fee > 0) {
                    return 'Internships and scholarships must be free '
                        'to apply for (fee 0)';
                  }
                  return null;
                },
              ),
              TInput(
                'Official apply link (optional)',
                controller: _externalUrl,
                keyboardType: TextInputType.url,
                icon: Icons.open_in_new_outlined,
                hint: 'https://…',
                helper:
                    'Secondary only — students apply inside Talaash '
                    'with their profile as CV.',
              ),
              TInput(
                widget.adminMode
                    ? 'Source link (required)'
                    : 'Source link (optional)',
                controller: _sourceUrl,
                keyboardType: TextInputType.url,
                icon: Icons.link_outlined,
                hint: 'https://…',
                helper: widget.adminMode
                    ? 'Where you verified this opportunity. Shown to '
                          'students as the original source.'
                    : 'Helps the admin verify your listing faster.',
                validator: widget.adminMode
                    ? (v) => (v ?? '').trim().isEmpty
                          ? 'A verified opportunity needs its source link'
                          : null
                    : null,
              ),
              sectionHeader('Eligibility'),
              secondary(
                'Shown to students before they apply. Ineligible '
                'students are blocked with the reason.',
              ),
              const SizedBox(height: 14),
              _dropdown(
                label: 'Who can apply',
                value: _eligibilityGender,
                items: const [
                  ('all', 'Everyone'),
                  ('female', 'Female applicants only'),
                  ('male', 'Male applicants only'),
                ],
                onChanged: (v) => setState(() => _eligibilityGender = v),
              ),
              _dropdown(
                label: 'Province restriction',
                value: _eligibilityProvince,
                items: [
                  ('', 'All of Pakistan'),
                  for (final p in pakistanProvinces) (p, '$p only'),
                ],
                onChanged: (v) => setState(() => _eligibilityProvince = v),
              ),
              TInput(
                'City restriction (optional)',
                controller: _eligibilityCity,
                maxLength: 60,
                icon: Icons.location_on_outlined,
                hint: 'e.g. Sahiwal — leave blank for any city',
              ),
              TInput(
                'Minimum CGPA (optional)',
                controller: _minCgpa,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                icon: Icons.grade_outlined,
                hint: '3.00',
              ),
              TInput(
                'Eligible degrees (optional)',
                controller: _degrees,
                icon: Icons.school_outlined,
                hint: 'BS Computer Science, BS Software Engineering',
                helper:
                    'Comma-separated, exactly as students write '
                    'their degree on their profile.',
              ),
              Row(
                children: [
                  Expanded(
                    child: _dropdown(
                      label: 'Min semester',
                      value: '$_minSemester',
                      items: [
                        ('0', 'Any'),
                        for (var i = 1; i <= 12; i++) ('$i', 'Semester $i'),
                      ],
                      onChanged: (v) =>
                          setState(() => _minSemester = int.parse(v)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _dropdown(
                      label: 'Max semester',
                      value: '$_maxSemester',
                      items: [
                        ('0', 'Any'),
                        for (var i = 1; i <= 12; i++) ('$i', 'Semester $i'),
                      ],
                      onChanged: (v) =>
                          setState(() => _maxSemester = int.parse(v)),
                    ),
                  ),
                ],
              ),
              TButton(
                _saving
                    ? 'Saving…'
                    : widget.adminMode
                    ? 'Publish verified opportunity'
                    : 'Submit for admin approval',
                icon: Icons.check_rounded,
                onTap: _submit,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
