import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../shared/widgets/pieces.dart';
import '../data/opportunity_repository.dart';
import '../domain/opportunity.dart';

/// Shared opportunity UI: safeguard warning, status/expired badges,
/// the list card, and the applicants list companies/admins review.

Widget neverPayBanner() => Container(
  margin: const EdgeInsets.only(bottom: 16),
  padding: const EdgeInsets.all(14),
  decoration: BoxDecoration(
    color: const Color(0xFFFFF4E0),
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: const Color(0xFFF2C879)),
  ),
  child: const Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(Icons.shield_outlined, color: Color(0xFF9A6B00), size: 20),
      SizedBox(width: 10),
      Expanded(
        child: Text(
          neverPayWarning,
          style: TextStyle(
            color: Color(0xFF6B4A00),
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            height: 1.45,
          ),
        ),
      ),
    ],
  ),
);

Widget opportunityBadge(String label, {bool danger = false}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  decoration: BoxDecoration(
    color: danger ? const Color(0xFFFDECEA) : Pal.lilac,
    borderRadius: BorderRadius.circular(999),
    border: Border.all(
      color: danger
          ? const Color(0xFFF5C6C0)
          : Pal.tealDeep.withValues(alpha: .35),
    ),
  ),
  child: Text(
    label,
    style: TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w800,
      color: danger ? const Color(0xFFB3261E) : Pal.purple,
    ),
  ),
);

/// Badges for one opportunity: type, moderation status (when not
/// plain approved), Expired, Verified, countdown, applications.
List<Widget> opportunityBadges(Opportunity o, {bool showCount = false}) {
  final now = DateTime.now();
  final expired = o.isExpiredAt(now);
  return [
    opportunityBadge(opportunityTypeLabel(o.type)),
    if (o.status == 'pending')
      opportunityBadge('Pending admin approval', danger: true),
    if (o.status == 'rejected') opportunityBadge('Rejected', danger: true),
    if (o.status == 'removed') opportunityBadge('Removed', danger: true),
    if (expired) opportunityBadge('Expired', danger: true),
    if (!expired && o.status == 'approved')
      opportunityBadge(deadlineCountdown(o.deadline, now)),
    if (o.isVerified) opportunityBadge('Verified by Talaash'),
    if (showCount)
      opportunityBadge(
        o.applicationsCount == 1
            ? '1 application'
            : '${o.applicationsCount} applications',
      ),
  ];
}

class OpportunityCard extends StatelessWidget {
  const OpportunityCard({
    super.key,
    required this.opportunity,
    required this.onTap,
    this.showCount = false,
    this.footer,
  });
  final Opportunity opportunity;
  final VoidCallback onTap;
  final bool showCount;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final o = opportunity;
    final eligibility = eligibilitySummary(o);
    return TCard(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: opportunityBadges(o, showCount: showCount),
            ),
            const SizedBox(height: 10),
            tTitle(o.title, size: 18),
            const SizedBox(height: 4),
            secondary(
              [
                o.organization,
                if (o.locationLabel.isNotEmpty) o.locationLabel,
              ].join(' · '),
            ),
            const SizedBox(height: 6),
            secondary(
              'Deadline: ${formatDeadline(o.deadline)}'
              '${o.isExpiredAt(DateTime.now()) ? '' : ' (${deadlineCountdown(o.deadline, DateTime.now())})'}',
            ),
            if (eligibility.isNotEmpty) ...[
              const SizedBox(height: 6),
              secondary('Eligibility: ${eligibility.join(' · ')}'),
            ],
            if (o.fee > 0) ...[
              const SizedBox(height: 6),
              Text(
                'Poster mentions a fee of PKR ${o.fee}. '
                'Never pay to apply — report this if money is demanded.',
                style: const TextStyle(
                  color: Color(0xFFB3261E),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (o.status == 'rejected' && o.rejectionReason.isNotEmpty) ...[
              const SizedBox(height: 6),
              secondary('Admin note: ${o.rejectionReason}'),
            ],
            if (footer != null) ...[const SizedBox(height: 12), footer!],
          ],
        ),
      ),
    );
  }
}

/// Applicants for one opportunity with profile-CV summary and the
/// owner's status actions. Used by the company view (own listings)
/// and the admin view (verified listings).
class OpportunityApplicants extends StatelessWidget {
  const OpportunityApplicants({
    super.key,
    required this.opportunity,
    required this.applications,
  });
  final Opportunity opportunity;
  final List<Map<String, dynamic>> applications;

  @override
  Widget build(BuildContext context) {
    final mine = applications
        .where((a) => a['targetId'] == opportunity.id)
        .toList();
    if (mine.isEmpty) {
      return secondary('No applications yet.');
    }
    final byStatus = <String, int>{};
    for (final a in mine) {
      final status = '${a['status'] ?? 'Pending'}';
      byStatus[status] = (byStatus[status] ?? 0) + 1;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            opportunityBadge(
              mine.length == 1
                  ? '1 application'
                  : '${mine.length} applications',
            ),
            for (final entry in byStatus.entries)
              opportunityBadge('${entry.key}: ${entry.value}'),
          ],
        ),
        const SizedBox(height: 12),
        for (final a in mine) _ApplicantTile(application: a),
      ],
    );
  }
}

class _ApplicantTile extends StatelessWidget {
  const _ApplicantTile({required this.application});
  final Map<String, dynamic> application;

  @override
  Widget build(BuildContext context) {
    final a = application;
    final status = '${a['status'] ?? 'Pending'}';
    final cv = a['cv'] is Map
        ? Map<String, dynamic>.from(a['cv'] as Map)
        : const <String, dynamic>{};
    final next = switch (status) {
      'Pending' => ['Shortlisted', 'Rejected'],
      'Shortlisted' => ['Accepted', 'Rejected'],
      'Accepted' => ['Completed', 'Rejected'],
      _ => const <String>[],
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Pal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${a['applicantName'] ?? 'Talaash user'}',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              opportunityBadge(status),
            ],
          ),
          const SizedBox(height: 8),
          if (cv.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if ('${cv['university'] ?? ''}'.isNotEmpty)
                  tag('${cv['university']}'),
                if ('${cv['degree'] ?? ''}'.isNotEmpty) tag('${cv['degree']}'),
                if (cv['semester'] != null) tag('Semester ${cv['semester']}'),
                if (cv['cgpa'] != null)
                  tag('CGPA ${(cv['cgpa'] as num).toStringAsFixed(2)}'),
                if ('${cv['affiliation'] ?? ''}'.isNotEmpty)
                  tag('${cv['affiliation']}'),
                for (final skill in (cv['skills'] as List? ?? const []))
                  tag('$skill'),
              ],
            ),
          const SizedBox(height: 8),
          secondary('${a['message'] ?? ''}'),
          if (next.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: [
                for (final target in next)
                  TextButton(
                    onPressed: () async {
                      try {
                        await OpportunityRepository().updateApplicationStatus(
                          '${a['_id']}',
                          target,
                        );
                        if (context.mounted) {
                          toast(context, 'Application is now $target');
                        }
                      } catch (_) {
                        if (context.mounted) {
                          toast(
                            context,
                            'Could not update this application. '
                            'Please try again.',
                          );
                        }
                      }
                    },
                    child: Text(target),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Stream states shared by the opportunity screens: loading,
/// honest error (never a fake empty list), empty message.
Widget opportunityStreamBody<T>({
  required AsyncSnapshot<T> snapshot,
  required String emptyMessage,
  required bool Function(T data) isEmpty,
  required List<Widget> Function(T data) children,
}) {
  if (snapshot.connectionState == ConnectionState.waiting &&
      !snapshot.hasData) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Center(child: CircularProgressIndicator()),
    );
  }
  if (snapshot.hasError) {
    return TCard(
      child: secondary(
        'Opportunities could not be loaded. Check your connection '
        'and try again.',
      ),
    );
  }
  final data = snapshot.data;
  if (data == null || isEmpty(data)) {
    return TCard(child: secondary(emptyMessage));
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: children(data),
  );
}
