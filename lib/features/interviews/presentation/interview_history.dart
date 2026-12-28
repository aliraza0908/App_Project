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

class InterviewHistoryPage extends StatefulWidget {
  const InterviewHistoryPage({super.key});

  @override
  State<InterviewHistoryPage> createState() => _InterviewHistoryPageState();
}

class _InterviewHistoryPageState extends State<InterviewHistoryPage> {
  final _searchController = TextEditingController();
  String _statusFilter = 'all';
  int _streamGeneration = 0;
  InterviewViewModel? _viewModelInstance;
  InterviewViewModel get _viewModel =>
      _viewModelInstance ??= InterviewViewModel(
        InterviewRepositoryImpl(InterviewFirestoreDatasource()),
      );

  @override
  void dispose() {
    _searchController.dispose();
    _viewModelInstance?.dispose();
    super.dispose();
  }

  String _dateLabel(BuildContext context, DateTime date) =>
      MaterialLocalizations.of(context).formatFullDate(date.toLocal());

  String _timeLabel(BuildContext context, DateTime date) =>
      MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay.fromDateTime(date.toLocal()),
      );

  Future<void> _refresh(String uid, bool isCompany) async {
    setState(() => _streamGeneration++);
    final stream = isCompany
        ? _viewModel.watchForCompany(uid)
        : _viewModel.watchForStudent(uid);
    try {
      await stream.first.timeout(const Duration(seconds: 10));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not refresh interview history: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = TalaashScope.of(context);
    final isCompany = store.role == 'client';
    final uid = store.uid;
    return TPage(
      title: 'Interview history',
      subtitle: isCompany
          ? 'Review interview invites with students.'
          : 'Review your interview invitations and responses.',
      tag: '${isCompany ? 'COMPANY' : 'STUDENT'} / INTERVIEW HISTORY',
      onRefresh: uid == null ? null : () => _refresh(uid, isCompany),
      children: [
        TextField(
          controller: _searchController,
          decoration: const InputDecoration(
            labelText: 'Search interviews',
            hintText: 'Company or student',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _statusFilter,
          decoration: const InputDecoration(
            labelText: 'Filter by status',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: 'all', child: Text('All statuses')),
            DropdownMenuItem(value: 'invited', child: Text('Invited')),
            DropdownMenuItem(value: 'accepted', child: Text('Accepted')),
            DropdownMenuItem(value: 'declined', child: Text('Declined')),
            DropdownMenuItem(
              value: 'reschedule_requested',
              child: Text('Reschedule requested'),
            ),
            DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
          ],
          onChanged: (value) => setState(() => _statusFilter = value ?? 'all'),
        ),
        const SizedBox(height: 10),
        TButton(
          'Reminder settings',
          outline: true,
          icon: Icons.notifications_active_outlined,
          onTap: () => Nav.go(context, 'interview_reminder_settings'),
        ),
        if (uid == null)
          const EmptyState(
            icon: Icons.event_busy_outlined,
            title: 'Sign in required',
            message: 'Sign in to see interview history.',
          )
        else
          StreamBuilder<List<Interview>>(
            key: ValueKey(_streamGeneration),
            stream: isCompany
                ? _viewModel.watchForCompany(uid)
                : _viewModel.watchForStudent(uid),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return InterviewLoadError(
                  message: 'Could not load interview history. Check your connection.',
                  onRetry: () => setState(() => _streamGeneration++),
                );
              }
              final interviews = [...?snapshot.data]
                ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
              final query = _searchController.text.trim().toLowerCase();
              final filtered = interviews.where((interview) {
                final participantName = isCompany
                    ? interview.studentName
                    : interview.companyName;
                return (_statusFilter == 'all' ||
                        interview.status == _statusFilter) &&
                    (query.isEmpty ||
                        participantName.toLowerCase().contains(query));
              }).toList();
              if (snapshot.connectionState == ConnectionState.waiting &&
                  interviews.isEmpty) {
                return const InterviewListLoading();
              }
              if (interviews.isEmpty) {
                return EmptyState(
                  icon: Icons.event_available_outlined,
                  title: 'No interview history',
                  message: 'Your interview invites and responses will appear here.',
                  ctaLabel: isCompany ? 'Schedule an interview' : 'My interviews',
                  onCta: () => Nav.go(
                    context,
                    isCompany ? 'company_interviews' : 'student_interviews',
                  ),
                );
              }
              if (filtered.isEmpty) {
                return EmptyState(
                  icon: Icons.search_off_outlined,
                  title: 'No matching interviews',
                  message: 'Try another name or status filter.',
                  ctaLabel: 'Clear filters',
                  onCta: () => setState(() {
                    _searchController.clear();
                    _statusFilter = 'all';
                  }),
                );
              }
              return Column(
                children: [
                  for (final interview in filtered)
                    Semantics(
                      container: true,
                      label:
                          'Interview with '
                          '${isCompany ? interview.studentName : interview.companyName}. '
                          '${_dateLabel(context, interview.scheduledAt)} '
                          'at ${_timeLabel(context, interview.scheduledAt)}. '
                          'Status: ${interview.status.replaceAll('_', ' ')}.',
                      child: TCard(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.event_note_outlined),
                          title: Text(
                            isCompany
                                ? interview.studentName
                                : interview.companyName,
                          ),
                          subtitle: Text(
                            '${_dateLabel(context, interview.scheduledAt)} · '
                            '${_timeLabel(context, interview.scheduledAt)}',
                          ),
                          isThreeLine: true,
                          trailing: InterviewStatusBadge(
                            status: interview.status,
                          ),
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
}
