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

class CompanyInterviewsPage extends StatefulWidget {
  const CompanyInterviewsPage({super.key});

  @override
  State<CompanyInterviewsPage> createState() => _CompanyInterviewsPageState();
}

class _CompanyInterviewsPageState extends State<CompanyInterviewsPage> {
  InterviewViewModel? _viewModelInstance;
  InterviewViewModel get _viewModel =>
      _viewModelInstance ??= InterviewViewModel(
        InterviewRepositoryImpl(InterviewFirestoreDatasource()),
      );
  late final DateTime _initialSchedule = () {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 10);
  }();
  String? _studentId;
  late DateTime _scheduledAt = _initialSchedule;
  bool _sending = false;
  int _streamGeneration = 0;

  @override
  void dispose() {
    _viewModelInstance?.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _scheduledAt.isBefore(DateTime.now())
          ? DateTime.now()
          : _scheduledAt,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _scheduledAt = DateTime(
        selected.year,
        selected.month,
        selected.day,
        _scheduledAt.hour,
        _scheduledAt.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledAt),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _scheduledAt = DateTime(
        _scheduledAt.year,
        _scheduledAt.month,
        _scheduledAt.day,
        selected.hour,
        selected.minute,
      );
    });
  }

  Future<void> _sendInvite(TalaashStore store, List<TMember> students) async {
    if (store.uid == null) {
      _showMessage('Sign in again before scheduling an interview.');
      return;
    }
    final student = students.where((m) => m.uid == _studentId).firstOrNull;
    if (student?.uid == null) {
      _showMessage('Choose a student before sending an invite.');
      return;
    }
    if (!_scheduledAt.isAfter(DateTime.now())) {
      _showMessage('Choose a future date and time.');
      return;
    }
    if (_sending) return;

    setState(() => _sending = true);
    try {
      await _viewModel.create(
        Interview(
          companyId: store.uid!,
          companyName: store.companyDisplayNameValue,
          studentId: student!.uid!,
          studentName: student.name,
          scheduledAt: _scheduledAt,
        ),
      );
      if (mounted) _showMessage('Interview invite sent.');
    } catch (error) {
      if (mounted) _showMessage('Could not send invite: $error');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _refreshInterviews(String companyId) async {
    setState(() => _streamGeneration++);
    try {
      await _viewModel
          .watchForCompany(companyId)
          .first
          .timeout(const Duration(seconds: 10));
    } catch (error) {
      if (mounted) {
        _showMessage('Could not refresh interviews: $error');
      }
    }
  }

  String _dateLabel(BuildContext context) =>
      MaterialLocalizations.of(context).formatFullDate(_scheduledAt);

  String _timeLabel(BuildContext context) =>
      MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay.fromDateTime(_scheduledAt),
      );

  @override
  Widget build(BuildContext context) {
    final store = TalaashScope.of(context);
    final students = store.members
        .where(
          (member) =>
              member.role == 'student' &&
              member.uid != null &&
              !member.blocked,
        )
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final selectedStudentId = students.any((m) => m.uid == _studentId)
        ? _studentId
        : null;

    return TPage(
      title: 'Schedule an interview',
      subtitle:
          'Choose a student and a 60-minute time. Times are shown in your local timezone.',
      tag: 'COMPANY / INTERVIEWS',
      onRefresh: store.uid == null
          ? null
          : () => _refreshInterviews(store.uid!),
      children: [
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedStudentId,
                decoration: const InputDecoration(
                  labelText: 'Student',
                  border: OutlineInputBorder(),
                ),
                hint: const Text('Choose a student'),
                items: [
                  for (final student in students)
                    DropdownMenuItem(
                      value: student.uid,
                      child: Text(student.name),
                    ),
                ],
                onChanged: (value) => setState(() => _studentId = value),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Tooltip(
                      message: 'Choose interview date',
                      child: OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(_dateLabel(context)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Tooltip(
                      message: 'Choose interview time',
                      child: OutlinedButton.icon(
                        onPressed: _pickTime,
                        icon: const Icon(Icons.schedule_outlined),
                        label: Text(_timeLabel(context)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TButton(
                _sending ? 'Sending...' : 'Send interview invite',
                icon: Icons.send_outlined,
                onTap: _sending ? () {} : () => _sendInvite(store, students),
              ),
              if (students.isEmpty) ...[
                const SizedBox(height: 10),
                secondary('No students are available to invite yet.'),
              ],
            ],
          ),
        ),
        TButton(
          'Interview history',
          outline: true,
          icon: Icons.history_outlined,
          onTap: () => Nav.go(context, 'interview_history'),
        ),
        sectionHeader('Your interview invites'),
        if (store.uid == null)
          const EmptyState(
            icon: Icons.event_busy_outlined,
            title: 'Sign in required',
            message: 'Sign in to schedule and review interviews.',
          )
        else
          StreamBuilder<List<Interview>>(
            key: ValueKey(_streamGeneration),
            stream: _viewModel.watchForCompany(store.uid!),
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
                  title: 'No interviews yet',
                  message:
                      'When you invite a student, the invitation and its response will appear here.',
                  ctaLabel: 'Discover students',
                  onCta: () => Nav.go(context, 'talent_search'),
                );
              }
              return Column(
                children: [
                  for (final interview in interviews)
                    Semantics(
                      container: true,
                      label:
                          'Interview with ${interview.studentName}. '
                          '${_dateLabelFor(context, interview.scheduledAt)} '
                          'at ${_timeLabelFor(context, interview.scheduledAt)}. '
                          'Status: ${interview.status.replaceAll('_', ' ')}.',
                      child: TCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(interview.studentName),
                              subtitle: Text(
                                '${_dateLabelFor(context, interview.scheduledAt)} · '
                                '${_timeLabelFor(context, interview.scheduledAt)}',
                              ),
                              leading: const Icon(Icons.event_outlined),
                              trailing: InterviewStatusBadge(
                                status: interview.status,
                              ),
                              onTap: () => Nav.open(
                                context,
                                'interview_detail',
                                interview,
                              ),
                            ),
                            if (interview.status ==
                                    InterviewStatus.rescheduleRequested &&
                                interview.requestedAt != null) ...[
                              secondary(
                                'Requested time: '
                                '${_dateLabelFor(context, interview.requestedAt!)} · '
                                '${_timeLabelFor(context, interview.requestedAt!)}',
                              ),
                              Wrap(
                                spacing: 8,
                                children: [
                                  FilledButton(
                                    onPressed: _sending
                                        ? null
                                        : () => _respondToRequest(
                                              interview,
                                              approve: true,
                                            ),
                                    child: const Text('Approve new time'),
                                  ),
                                  OutlinedButton(
                                    onPressed: _sending
                                        ? null
                                        : () => _respondToRequest(
                                              interview,
                                              approve: false,
                                            ),
                                    child: const Text('Decline request'),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }

  String _dateLabelFor(BuildContext context, DateTime date) =>
      MaterialLocalizations.of(context).formatFullDate(date.toLocal());

  String _timeLabelFor(BuildContext context, DateTime date) =>
      MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay.fromDateTime(date.toLocal()),
      );

  Future<void> _respondToRequest(
    Interview interview, {
    required bool approve,
  }) async {
    setState(() => _sending = true);
    try {
      await _viewModel.respondToTimeRequest(
        interviewId: interview.id,
        approve: approve,
      );
      if (mounted) {
        _showMessage(
          approve ? 'New interview time approved.' : 'Time request declined.',
        );
      }
    } catch (error) {
      if (mounted) _showMessage('Could not update time request: $error');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
}
