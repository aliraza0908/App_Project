import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/notification_repository.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

/// Notifications from the real users/{uid}/notifications documents:
/// each alert carries its route and timestamp, tapping opens that
/// route, and "Mark all as read" only appears when alerts exist.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  void _open(BuildContext context, String? route, {String? actorId}) {
    final name = (route ?? '').replaceFirst('/', '').trim();
    // Client-page notifications open that client's page.
    if ((name == 'company_page' || name == 'talent_profile') &&
        actorId != null) {
      final s = TalaashScope.of(context);
      final member = s.members.where((m) => m.uid == actorId).firstOrNull;
      if (member != null) s.activeMemberId = member.id;
    }
    final known = Nav.entries.any((e) => e.path == name);
    if (known && name != 'notifications') {
      Nav.go(context, name);
    } else {
      toast(context, 'This notification has no page to open.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final uid = s.uid;
    return TPage(
      title: 'Notifications',
      subtitle: 'Recent activity in your Talaash space.',
      tag: 'UPDATES / ACTIVITY',
      children: [
        if (uid == null)
          const EmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'Sign in to see notifications',
            message:
                'New applications, messages and activity will appear here.',
          )
        else
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: NotificationRepository().watchNotifications(uid),
            builder: (context, snap) {
              if (snap.hasError) {
                // Fall back to the store's titles rather than a
                // dead screen; route/time are simply unavailable.
                return Column(
                  children: [
                    for (final alert in s.alerts)
                      TCard(
                        child: ListTile(
                          leading: const Icon(
                            Icons.notifications_active_outlined,
                            color: Pal.olive,
                          ),
                          title: Text(alert),
                        ),
                      ),
                    if (s.alerts.isEmpty)
                      const EmptyState(
                        icon: Icons.notifications_none_rounded,
                        title: 'You are all caught up',
                        message:
                            'New applications, messages and activity will appear here.',
                      ),
                    if (s.alerts.isNotEmpty)
                      TButton(
                        'Mark all as read',
                        onTap: s.markAlertsRead,
                        icon: Icons.done_all,
                      ),
                  ],
                );
              }
              if (!snap.hasData) return const SkeletonList(count: 2);
              final alerts = snap.data!;
              return Column(
                children: [
                  for (final alert in alerts)
                    TCard(
                      child: ListTile(
                        leading: alert['actorId'] != null
                            ? clickableAvatar(
                                context,
                                alert['actorName'] as String? ?? 'Talaash',
                                radius: 20,
                                photoUrl: alert['actorPhoto'] as String?,
                                uid: alert['actorId'] as String?,
                              )
                            : const Icon(
                                Icons.notifications_active_outlined,
                                color: Pal.olive,
                              ),
                        title: Text(alert['title'] as String? ?? ''),
                        subtitle: Text(
                          [
                            'Talaash activity',
                            relativeTime(
                              (alert['createdAt'] as Timestamp?)?.toDate(),
                            ),
                          ].where((x) => x.isNotEmpty).join(' · '),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _open(context, alert['route'] as String?, actorId: alert['actorId'] as String?),
                      ),
                    ),
                  if (alerts.isEmpty)
                    const EmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: 'You are all caught up',
                      message:
                          'New applications, messages and activity will appear here.',
                    ),
                  if (alerts.isNotEmpty)
                    TButton(
                      'Mark all as read',
                      onTap: s.markAlertsRead,
                      icon: Icons.done_all,
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}
