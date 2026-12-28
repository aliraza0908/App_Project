import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../data/datasources/interview_firestore_datasource.dart';
import '../data/repositories/interview_repository_impl.dart';
import '../domain/interview.dart';
import 'interview_status_badge.dart';
import 'interview_view_model.dart';

class InterviewDetailPage extends StatefulWidget {
  const InterviewDetailPage({super.key, required this.interview});

  final Interview interview;

  @override
  State<InterviewDetailPage> createState() => _InterviewDetailPageState();
}

class _InterviewDetailPageState extends State<InterviewDetailPage> {
  InterviewViewModel? _viewModelInstance;
  InterviewViewModel get _viewModel =>
      _viewModelInstance ??= InterviewViewModel(
        InterviewRepositoryImpl(InterviewFirestoreDatasource()),
      );
  bool _cancelling = false;

  @override
  void dispose() {
    _viewModelInstance?.dispose();
    super.dispose();
  }

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this interview?'),
        content: const Text(
          'The other participant will be notified and this time will be released.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep interview'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel interview'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _cancelling = true);
    try {
      await _viewModel.cancel(widget.interview.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Interview cancelled.')),
        );
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not cancel interview: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  Future<void> _addToCalendar() async {
    final interview = widget.interview;
    final start = interview.scheduledAt.toUtc();
    final end = start.add(Interview.duration);
    String calendarDate(DateTime date) =>
        date.toIso8601String().replaceAll(RegExp(r'[-:]|\.\d{3}'), '');
    final uri = Uri.https(
      'calendar.google.com',
      '/calendar/render',
      {
        'action': 'TEMPLATE',
        'text': 'Interview: ${interview.companyName} and ${interview.studentName}',
        'dates': '${calendarDate(start)}/${calendarDate(end)}',
        'details': 'Talaash interview. Current status: ${interview.status}.',
      },
    );
    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open a calendar app.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCompany =
        TalaashScope.of(context).uid == widget.interview.companyId;
    final date = widget.interview.scheduledAt.toLocal();
    final localizations = MaterialLocalizations.of(context);
    return TPage(
      title: 'Interview details',
      subtitle: 'Review the scheduled interview and its current status.',
      tag: 'INTERVIEW / DETAILS',
      children: [
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DetailRow(
                label: isCompany ? 'Student' : 'Company',
                value: isCompany
                    ? widget.interview.studentName
                    : widget.interview.companyName,
              ),
              const Divider(height: 28),
              _DetailRow(
                label: 'Date',
                value: localizations.formatFullDate(date),
              ),
              const SizedBox(height: 14),
              _DetailRow(
                label: 'Time',
                value:
                    '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date))} '
                    '(${Interview.duration.inMinutes} minutes)',
              ),
              const Divider(height: 28),
              Row(
                children: [
                  Text(
                    'Status',
                    style: TextStyle(
                      color: context.mutedColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  InterviewStatusBadge(status: widget.interview.status),
                ],
              ),
            ],
          ),
        ),
        if (widget.interview.status != InterviewStatus.cancelled &&
            widget.interview.status != InterviewStatus.declined)
          Semantics(
            button: true,
            label: 'Add this interview to your calendar',
            child: TButton(
              'Add to calendar',
              outline: true,
              icon: Icons.calendar_month_outlined,
              onTap: _addToCalendar,
            ),
          ),
        if (Interview.activeStatuses.contains(widget.interview.status))
          Semantics(
            button: true,
            label: 'Cancel interview with '
                '${isCompany ? widget.interview.studentName : widget.interview.companyName}',
            child: TButton(
              _cancelling ? 'Cancelling...' : 'Cancel interview',
              icon: Icons.event_busy_outlined,
              onTap: _cancelling ? () {} : _cancel,
              color: Colors.red,
            ),
          ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(
          color: context.mutedColor,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(fontSize: 17)),
    ],
  );
}
