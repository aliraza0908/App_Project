import 'package:flutter/material.dart';

import '../domain/interview.dart';

class InterviewStatusBadge extends StatelessWidget {
  const InterviewStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, background, foreground) = switch (status) {
      InterviewStatus.invited => (
        'Invited',
        const Color(0xFFFFF1D6),
        const Color(0xFF704600),
      ),
      InterviewStatus.accepted => (
        'Accepted',
        const Color(0xFFDDF4E5),
        const Color(0xFF14532D),
      ),
      InterviewStatus.declined => (
        'Declined',
        const Color(0xFFFFE4E4),
        const Color(0xFF8A1C1C),
      ),
      InterviewStatus.cancelled => (
        'Cancelled',
        const Color(0xFFE8E8EC),
        const Color(0xFF383842),
      ),
      InterviewStatus.rescheduleRequested => (
        'Time requested',
        const Color(0xFFE6E9FF),
        const Color(0xFF2D3477),
      ),
      _ => (
        status.replaceAll('_', ' '),
        const Color(0xFFE8E8EC),
        const Color(0xFF383842),
      ),
    };

    return Semantics(
      label: 'Interview status: $label',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            child: Text(
              label,
              style: TextStyle(
                color: foreground,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
