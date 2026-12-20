import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/platform_config.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import 'admin_log.dart';

/// Platform controls wired to config/platform in Firestore:
/// - Moderation tools off -> post/project moderation screens close
/// - Hiring workflow off -> clients cannot post new projects
class PlatformSettingsPage extends StatelessWidget {
  const PlatformSettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TPage(
      title: 'Platform controls',
      subtitle: 'Platform configuration for administrators.',
      tag: 'ADMIN / SETTINGS',
      children: [
        StreamBuilder<Map<String, bool>>(
          stream: PlatformConfig.watch(),
          builder: (context, snap) {
            final config =
                snap.data ??
                const {'moderationEnabled': true, 'hiringEnabled': true};
            Future<void> toggle(String key, bool value) async {
              final ok = await PlatformConfig.update(key, value);
              if (!context.mounted) return;
              if (ok) {
                await AdminLog.record(
                  action: 'platform_setting',
                  targetType: 'config',
                  targetId: 'platform',
                  details: '$key = $value',
                );
                if (!context.mounted) return;
                if (key == 'moderationEnabled') {
                  s.moderationEnabled = value;
                } else {
                  s.hiringEnabled = value;
                }
                s.refresh();
                toast(context, 'Platform setting saved');
              } else {
                toast(
                  context,
                  'Could not save. Check your connection and admin access.',
                );
              }
            }

            return TCard(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Moderation tools'),
                    subtitle: const Text(
                      'When off, post and project moderation screens are closed',
                    ),
                    value: config['moderationEnabled'] ?? true,
                    onChanged: (v) => toggle('moderationEnabled', v),
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('Hiring workflow'),
                    subtitle: const Text(
                      'When off, clients cannot post new projects',
                    ),
                    value: config['hiringEnabled'] ?? true,
                    onChanged: (v) => toggle('hiringEnabled', v),
                  ),
                ],
              ),
            );
          },
        ),
        TButton(
          'Return to dashboard',
          onTap: () => Nav.go(context, 'admin_dashboard'),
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
}
