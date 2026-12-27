import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/notification_repository.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../../data/retention_repository.dart';
import '../../retention/domain/retention_logic.dart';
import '../domain/linkedin_profile.dart';

/// Notifications from the real users/{uid}/notifications documents:
/// each alert carries its route and timestamp, tapping opens that
/// route, and "Mark all as read" only appears when alerts exist.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  NotificationFilter _filter = NotificationFilter.all;

  IconData _typeIcon(String? type) => switch (type) {
    'mention' => Icons.alternate_email_rounded,
    'post_comment' => Icons.mode_comment_outlined,
    'post_repost' => Icons.repeat_rounded,
    'post_published' => Icons.dynamic_feed_outlined,
    'connection_invitation' => Icons.person_add_alt_1_outlined,
    'connection_accepted' => Icons.people_outline,
    'recommendation_request' => Icons.rate_review_outlined,
    'follower_update' => Icons.campaign_outlined,
    _ => Icons.notifications_active_outlined,
  };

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
            stream: NotificationRepository().watchAllNotifications(uid),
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
              // Digest preference groups/hides activity alerts;
              // profile views live in "Who viewed" (Retention),
              // never in this list. Messages are never hidden.
              return FutureBuilder(
                future: RetentionRepository().loadOwnState(uid),
                builder: (context, prefSnap) {
                  final pref =
                      prefSnap.data?.digest ?? DigestPreference.instant;
                  final alerts = snap.data!
                      .where(
                        (a) => notificationVisibleInList(
                          type: a['type'] as String?,
                          pref: pref,
                        ),
                      )
                      .where(
                        (a) => notificationMatchesFilter(
                          _filter,
                          type: a['type'] as String?,
                          route: a['route'] as String?,
                          title: a['title'] as String? ?? '',
                        ),
                      )
                      .toList();
                  String? lastBucket;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 9,
                        children: [
                          for (final entry in const [
                            (NotificationFilter.all, 'All'),
                            (NotificationFilter.opportunities, 'Opportunities'),
                            (NotificationFilter.myPosts, 'My posts'),
                            (NotificationFilter.mentions, 'Mentions'),
                          ])
                            ChoiceChip(
                              label: Text(entry.$2),
                              selected: _filter == entry.$1,
                              onSelected: (_) =>
                                  setState(() => _filter = entry.$1),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (pref == DigestPreference.daily ||
                          pref == DigestPreference.weekly)
                        TCard(
                          child: Text(
                            '${pref.label}: ${alerts.length} '
                            'notification${alerts.length == 1 ? '' : 's'} '
                            'grouped below. Change this in Settings.',
                          ),
                        ),
                      for (final alert in alerts) ...[
                        Builder(
                          builder: (_) {
                            final bucket = digestBucket(
                              at:
                                  (alert['createdAt'] as Timestamp?)
                                      ?.toDate() ??
                                  DateTime.now(),
                              now: DateTime.now(),
                              pref: pref,
                            );
                            if (bucket == lastBucket || bucket.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            lastBucket = bucket;
                            return sectionHeader(bucket);
                          },
                        ),
                        Builder(
                          builder: (_) {
                            final unread = alert['read'] != true;
                            final id = alert['_id'] as String?;
                            return TCard(
                              color: unread
                                  ? Pal.tealDeep.withValues(alpha: .08)
                                  : context.surfaceColor,
                              child: ListTile(
                                leading: Stack(
                                  children: [
                                    alert['actorId'] != null
                                        ? clickableAvatar(
                                            context,
                                            alert['actorName'] as String? ??
                                                'Talaash',
                                            radius: 20,
                                            photoUrl:
                                                alert['actorPhoto'] as String?,
                                            uid: alert['actorId'] as String?,
                                          )
                                        : Icon(
                                            _typeIcon(alert['type'] as String?),
                                            color: Pal.olive,
                                          ),
                                    Positioned(
                                      right: -2,
                                      bottom: -2,
                                      child: Icon(
                                        _typeIcon(alert['type'] as String?),
                                        size: 14,
                                        color: Pal.tealDeep,
                                      ),
                                    ),
                                  ],
                                ),
                                title: Text(
                                  alert['title'] as String? ?? '',
                                  style: TextStyle(
                                    fontWeight: unread
                                        ? FontWeight.w900
                                        : FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  [
                                    if (unread) 'New',
                                    relativeTime(
                                      (alert['createdAt'] as Timestamp?)
                                          ?.toDate(),
                                    ),
                                  ].where((x) => x.isNotEmpty).join(' · '),
                                ),
                                trailing: Wrap(
                                  spacing: 2,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    if (unread)
                                      Container(
                                        width: 10,
                                        height: 10,
                                        decoration: const BoxDecoration(
                                          color: Pal.tealDeep,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    PopupMenuButton<String>(
                                      tooltip: 'Notification actions',
                                      onSelected: (v) {
                                        if (id == null) return;
                                        if (v == 'delete') {
                                          s.deleteNotification(id);
                                          toast(
                                            context,
                                            'Notification deleted',
                                          );
                                        } else if (v == 'read') {
                                          s.markNotificationRead(id);
                                        }
                                      },
                                      itemBuilder: (_) => [
                                        if (unread)
                                          const PopupMenuItem(
                                            value: 'read',
                                            child: Text('Mark as read'),
                                          ),
                                        const PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Delete notification'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                onTap: () {
                                  if (id != null && unread) {
                                    s.markNotificationRead(id);
                                  }
                                  _open(
                                    context,
                                    alert['route'] as String?,
                                    actorId: alert['actorId'] as String?,
                                  );
                                },
                              ),
                            );
                          },
                        ),
                      ],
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
              );
            },
          ),
      ],
    );
  }
}
