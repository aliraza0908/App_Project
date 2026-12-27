import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/member_directory.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../auth/data/repositories/auth_repository_impl.dart';
import '../../auth/domain/account_deletion.dart';
import '../../retention/presentation/retention_cards.dart';
import 'profile_widgets.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TPage(
      title: 'Your settings',
      subtitle: 'Choose how Talaash works for you.',
      tag: 'PREFERENCES / ACCOUNT',
      children: [
        // LinkedIn-style settings list (gear menu destinations).
        TCard(
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline_rounded),
                title: const Text('Edit intro'),
                subtitle: const Text('Name, headline, city, username'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showEditIntroSheet(context),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.contact_mail_outlined),
                title: const Text('Contact info & privacy'),
                subtitle: Text(
                  'Visible to: ${switch (s.contactPrivacy) {
                    'everyone' => 'Everyone',
                    'only_me' => 'Only me',
                    _ => 'Connections only',
                  }}',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showEditIntroSheet(context),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.work_outline_rounded),
                title: const Text('Open to work'),
                subtitle: Text(
                  s.openToWork
                      ? s.openTo.join(', ')
                      : 'Off — turn on to show recruiters you are open',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showOpenToEditor(context),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.cake_outlined),
                title: const Text('Birthday'),
                subtitle: Text(
                  s.showBirthday && s.birthdayMonth != null
                      ? 'Shared with connections (${s.birthdayDay}/${s.birthdayMonth})'
                      : 'Not shared with connections',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Nav.go(context, 'people_discovery'),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.tune_rounded),
                title: const Text('Opportunity preferences & alerts'),
                subtitle: Text(s.oppAlerts ? 'Alerts on' : 'Alerts off'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Nav.go(context, 'opportunities'),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.bookmark_border_rounded),
                title: const Text('Saved items'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Nav.go(context, 'saved_items'),
              ),
            ],
          ),
        ),
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Appearance',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  for (final option in [
                    ('system', 'System'),
                    ('light', 'Light'),
                    ('dark', 'Dark'),
                  ])
                    ChoiceChip(
                      label: Text(option.$2),
                      selected: s.themeModeName == option.$1,
                      onSelected: (_) => s.setThemeMode(option.$1),
                    ),
                ],
              ),
            ],
          ),
        ),
        TCard(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Discoverable profile'),
                subtitle: const Text(
                  'When off, you are hidden from People and talent search',
                ),
                value: s.discoverable,
                onChanged: (v) async {
                  final previous = s.discoverable;
                  s.discoverable = v;
                  s.refresh();
                  // Written to the real profile document; People and
                  // talent search filter on this field.
                  final ok = await MemberDirectory.updateOwnProfile(s.uid, {
                    'discoverable': v,
                  });
                  if (!ok) {
                    s.discoverable = previous;
                    s.refresh();
                    if (context.mounted) {
                      toast(
                        context,
                        'Could not save this setting. Check your connection and try again.',
                      );
                    }
                  }
                },
              ),
              const Divider(),
              SwitchListTile(
                title: const Text('Show only saved feed posts'),
                subtitle: const Text('Filter your feed to bookmarked posts'),
                value: s.onlySavedFeed,
                onChanged: (v) {
                  s.onlySavedFeed = v;
                  s.refresh();
                },
              ),
            ],
          ),
        ),
        const DigestPreferenceCard(),
        const LeaderboardOptInCard(),
        TButton(
          'Saved items',
          outline: true,
          onTap: () => Nav.go(context, 'saved_items'),
        ),
        space,
        const TeamSection(),
        space,
        TButton(
          'Delete account',
          outline: true,
          icon: Icons.delete_outline,
          onTap: () => _confirmDelete(context),
        ),
        space,
        TButton(
          'Sign out',
          icon: Icons.logout,
          onTap: () => confirmSignOut(context),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final s = TalaashScope.of(context);
    final providers = s.authRepository.providerIds;
    final hasPassword = providers.contains('password');
    final providerName = providers.contains('google.com')
        ? 'Google'
        : providers.contains('apple.com')
        ? 'Apple'
        : providers.contains('github.com')
        ? 'GitHub'
        : 'your sign-in provider';
    final passwordController = TextEditingController();
    final confirmController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete account?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This permanently deletes your Talaash account. This cannot be undone.',
              ),
              const SizedBox(height: 10),
              const Text(
                'Deleted immediately:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              for (final item in accountDeletionRemoves) Text('• $item'),
              const SizedBox(height: 10),
              const Text(
                'Kept for payment records:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              for (final item in accountDeletionRetains) Text('• $item'),
              const SizedBox(height: 14),
              if (hasPassword)
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Enter your password to confirm',
                  ),
                )
              else
                Text(
                  'You signed in with $providerName, so there is no password to enter. Tap Delete and confirm with $providerName to prove this is your account.',
                ),
              const SizedBox(height: 14),
              TextField(
                controller: confirmController,
                decoration: const InputDecoration(
                  labelText: 'Type DELETE to confirm',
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
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete permanently',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    if (hasPassword && passwordController.text.isEmpty) {
      toast(context, 'Enter your password to confirm account deletion.');
      return;
    }
    if (!isDeleteConfirmation(confirmController.text)) {
      toast(context, 'Type DELETE exactly to confirm permanent deletion.');
      return;
    }
    final vm = TalaashScope.auth(context);
    final ok = await vm.deleteAccount(passwordController.text);
    if (!context.mounted) return;
    if (ok) {
      toast(context, 'Account deleted');
      Nav.replace(context, 'welcome');
    } else {
      toast(context, vm.error ?? 'Could not delete account. Please try again.');
    }
  }
}
