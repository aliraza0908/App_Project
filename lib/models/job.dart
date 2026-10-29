import 'package:flutter/material.dart';

/// Marketplace ki 3 types (proposal ke mutabiq)
enum JobType { gig, job, startup }

extension JobTypeInfo on JobType {
  String get label {
    switch (this) {
      case JobType.gig:
        return 'Gig';
      case JobType.job:
        return 'Fresher Job';
      case JobType.startup:
        return 'Startup';
    }
  }
}

/// Ek job / gig / startup post ka data.
class Job {
  final String id;
  final String title;
  final String clientName;
  final bool clientVerified;
  final JobType type;
  final String category;
  final int budgetMin;
  final int budgetMax;

  /// Agar ye diya ho to budget ki jagah ye text dikhta hai (jaise "Equity").
  final String? budgetLabel;

  /// Job ke liye "/ month" jaisa note
  final String budgetNote;

  /// AI Fair-Price Advisor ki suggested range (0 matlab nahi hai)
  final int fairMin;
  final int fairMax;

  final String deadline;
  final String postedAgo;
  final String description;
  final List<String> skills;
  final int proposals;
  final int matchPercent;
  final bool verifiedProOnly;
  final IconData icon;
  final Color color;

  const Job({
    required this.id,
    required this.title,
    required this.clientName,
    required this.type,
    required this.category,
    required this.budgetMin,
    required this.budgetMax,
    required this.deadline,
    required this.postedAgo,
    required this.description,
    required this.skills,
    required this.icon,
    required this.color,
    this.clientVerified = true,
    this.budgetLabel,
    this.budgetNote = '',
    this.fairMin = 0,
    this.fairMax = 0,
    this.proposals = 0,
    this.matchPercent = 80,
    this.verifiedProOnly = false,
  });

  /// Screen par dikhane wala budget text
  String get budgetText {
    if (budgetLabel != null) return budgetLabel!;
    return 'Rs. ${_format(budgetMin)} - ${_format(budgetMax)}$budgetNote';
  }

  /// Budget ka average (milestones nikalne ke liye)
  int get budgetAverage => ((budgetMin + budgetMax) / 2).round();

  /// 12000 -> 12,000
  static String format(int n) => _format(n);

  static String _format(int n) {
    final s = n.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write(',');
      buffer.write(s[i]);
    }
    return buffer.toString();
  }
}
