import 'package:flutter/material.dart';

import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../data/datasources/interview_firestore_datasource.dart';
import '../data/repositories/interview_repository_impl.dart';
import '../domain/interview.dart';
import 'interview_load_state.dart';
import 'interview_status_badge.dart';
import 'interview_view_model.dart';

class StudentInterviewsPage extends StatefulWidget {
  const StudentInterviewsPage({super.key});

  @override
  State<StudentInterviewsPage> createState() => _StudentInterviewsPageState();
}

class _StudentInterviewsPageState extends State<StudentInterviewsPage> {
  InterviewViewModel? _viewModelInstance;
  InterviewViewModel get _viewModel =>
      _viewModelInstance ??= InterviewViewModel(
        InterviewRepositoryImpl(InterviewFirestoreDatasource()),
      );
  bool _busy = false;
  int _streamGeneration = 0;

  @override
  void dispose() {
    _viewModelInstance?.dispose();
    super.dispose();
  }

  Future<void> _respond(
    Interview interview,
    String status,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _viewModel.respondToInvite(
        interviewId: interview.id,
        status: status,
      );
      if (mounted) {
        _showMessage(
          status == InterviewStatus.accepted
              ? 'Interview accepted.'
              : 'Interview declined.',
        );
      }
    } catch (error) {
      if (mounted) _showMessage('Could not update interview: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestTime(Interview interview) async {
    final now = DateTime.now();
    final maxDate = now.add(const Duration(days: 365));
    final currentSchedule = interview.scheduledAt.toLocal();
    final scheduledAt = currentSchedule.isAfter(now)
        ? currentSchedule
        : now.add(const Duration(days: 1));
    final initial = scheduledAt.isAfter(maxDate) ? maxDate : scheduledAt;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(maxDate.year, maxDate.month, maxDate.day),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted || _busy) return;

    final requestedAt = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!requestedAt.isAfter(DateTime.now())) {
      _showMessage('Choose a future date and time.');
      return;
    }
    setState(() => _busy = true);
    try {
      await _viewModel.requestTime(
        interviewId: interview.id,
        requestedAt: requestedAt,
      );
      if (mounted) _showMessage('Your new time was sent to the company.');
    } catch (error) {
      if (mounted) _showMessage('Could not request a new time: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _refreshInterviews(String studentId) async {
    setState(() => _streamGeneration++);
    try {
      await _viewModel
          .watchForStudent(studentId)
          .first
          .timeout(const Duration(seconds: 10));
    } catch (error) {
      if (mounted) {
        _showMessage('Could not refresh interviews: $error');
      }
    }
  }

  String _dateLabel(BuildContext context, DateTime date) =>
      MaterialLocalizations.of(context).formatFullDate(date.toLocal());

  String _timeLabel(BuildContext context, DateTime date) =>
      MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay.fromDateTime(date.toLocal()),
      );

  @override
  Widget build(BuildContext context) {
    final store = TalaashScope.of(context);
    return TPage(
      title: 'My interviews',
      subtitle: 'Review invitations and respond or suggest another time.',
      tag: 'STUDENT / INTERVIEWS',
      onRefresh: store.uid == null
          ? null
          : () => _refreshInterviews(store.uid!),
      children: [
        TButton(
          'Interview history',
          outline: true,
          icon: Icons.history_outlined,
          onTap: () => Nav.go(context, 'interview_history'),
        ),
        if (store.uid == null)
          const EmptyState(
            icon: Icons.event_busy_outlined,
            title: 'Sign in required',
            message: 'Sign in to review interview invitations.',
          )
        else
          StreamBuilder<List<Interview>>(
            key: ValueKey(_streamGeneration),
            stream: _viewModel.watchForStudent(store.uid!),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return InterviewLoadError(
                  message: 'Could not load interviews. Check your connection.',
                  onRetry: () => setState(() => _streamGeneration++),
                );
              }
              final interviews = snapshot.data ?? const <Interview>[];
              if (snapshot.connectionState == ConnectionState.waiting &&
                  interviews.isEmpty) {
                return const InterviewListLoading();
              }
              if (interviews.isEmpty) {
                return EmptyState(
                  icon: Icons.event_available_outlined,
                  title: 'No interview invites',
                  message:
                      'Company invitations and your responses will appear here.',
                  ctaLabel: 'Discover companies',
                  onCta: () => Nav.go(context, 'companies'),
                );
              }
              return Column(
                children: [
                  for (final interview in interviews)
                    _interviewCard(interview),
                ],
              );
            },
          ),
      ],
    );
  }

  Widget _interviewCard(Interview interview) {
    final waitingForCompany =
        interview.status == InterviewStatus.rescheduleRequested;
    return Semantics(
      container: true,
      label:
          'Interview with ${interview.companyName}. '
          '${_dateLabel(context, interview.scheduledAt)} '
          'at ${_timeLabel(context, interview.scheduledAt)}. '
          'Status: ${interview.status.replaceAll('_', ' ')}.',
      child: TCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                interview.companyName,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              onTap: () => Nav.open(context, 'interview_detail', interview),
            ),
            const SizedBox(height: 4),
            Text(
              '${_dateLabel(context, interview.scheduledAt)} · '
              '${_timeLabel(context, interview.scheduledAt)}',
            ),
            const SizedBox(height: 8),
            InterviewStatusBadge(status: interview.status),
            if (waitingForCompany && interview.requestedAt != null) ...[
              const SizedBox(height: 6),
              secondary(
                'Proposed: ${_dateLabel(context, interview.requestedAt!)} · '
                '${_timeLabel(context, interview.requestedAt!)} '
                '(waiting for company approval)',
              ),
            ],
            if (interview.status == InterviewStatus.invited ||
                interview.status == InterviewStatus.accepted) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (interview.status == InterviewStatus.invited)
                    Semantics(
                      button: true,
                      label:
                          'Accept interview invitation '
                          'from ${interview.companyName}',
                      child: FilledButton(
                        onPressed: _busy
                            ? null
                            : () => _respond(
                                  interview,
                                  InterviewStatus.accepted,
                                ),
                        child: const Text('Accept'),
                      ),
                    ),
                  if (interview.status == InterviewStatus.invited)
                    Semantics(
                      button: true,
                      label:
                          'Decline interview invitation '
                          'from ${interview.companyName}',
                      child: OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _respond(
                                  interview,
                                  InterviewStatus.declined,
                                ),
                        child: const Text('Decline'),
                      ),
                    ),
                  Semantics(
                    button: true,
                    label:
                        'Request another interview time '
                        'with ${interview.companyName}',
                    child: OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _requestTime(interview),
                      icon: const Icon(Icons.schedule_outlined),
                      label: const Text('Request another time'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
