import 'package:flutter/material.dart';

import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../data/datasources/interview_firestore_datasource.dart';
import '../data/repositories/interview_repository_impl.dart';
import 'interview_view_model.dart';

class InterviewReminderSettingsPage extends StatefulWidget {
  const InterviewReminderSettingsPage({super.key});

  @override
  State<InterviewReminderSettingsPage> createState() =>
      _InterviewReminderSettingsPageState();
}

class _InterviewReminderSettingsPageState
    extends State<InterviewReminderSettingsPage> {
  InterviewViewModel? _viewModelInstance;
  InterviewViewModel get _viewModel =>
      _viewModelInstance ??= InterviewViewModel(
        InterviewRepositoryImpl(InterviewFirestoreDatasource()),
      );
  Future<bool>? _setting;
  bool _started = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final uid = TalaashScope.of(context).uid;
    _setting = uid == null
        ? Future.error(StateError('Sign in to load settings.'))
        : _viewModel.getReminderEnabled(uid);
  }

  @override
  void dispose() {
    _viewModelInstance?.dispose();
    super.dispose();
  }

  Future<void> _setEnabled(String uid, bool enabled) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await _viewModel.setReminderEnabled(uid, enabled);
      if (mounted) setState(() => _setting = Future.value(enabled));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save reminder setting: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = TalaashScope.of(context).uid;
    return TPage(
      title: 'Interview reminders',
      subtitle: 'Choose whether Talaash sends interview reminders.',
      tag: 'INTERVIEWS / SETTINGS',
      children: [
        if (uid == null)
          const EmptyState(
            icon: Icons.notifications_off_outlined,
            title: 'Sign in required',
            message: 'Sign in to change interview reminders.',
          )
        else
          FutureBuilder<bool>(
            future: _setting,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return TCard(
                  child: Column(
                    children: [
                      Text('Could not load reminder settings: ${snapshot.error}'),
                      const SizedBox(height: 12),
                      TButton(
                        'Try again',
                        icon: Icons.refresh,
                        onTap: () => setState(
                          () => _setting = _viewModel.getReminderEnabled(uid),
                        ),
                      ),
                    ],
                  ),
                );
              }
              if (!snapshot.hasData) return const SkeletonList(count: 1);
              return TCard(
                padding: 8,
                child: SwitchListTile(
                  title: const Text('24-hour interview reminders'),
                  subtitle: const Text(
                    'Get a reminder one day before each accepted interview.',
                  ),
                  value: snapshot.data!,
                  onChanged: _saving
                      ? null
                      : (enabled) => _setEnabled(uid, enabled),
                ),
              );
            },
          ),
      ],
    );
  }
}
