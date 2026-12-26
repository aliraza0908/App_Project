import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import 'admin_log.dart';

/// Admin activity log viewer (admin_logs, newest first). Entries are
/// immutable — firestore.rules forbids editing or deleting them.
class AdminActivityLogsPage extends StatelessWidget {
  const AdminActivityLogsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return TPage(
      title: 'Admin activity log',
      subtitle: 'Every admin action, recorded permanently.',
      tag: 'ADMIN / ACTIVITY',
      children: [
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: AdminLog.watch(),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting &&
                !snap.hasData) {
              return const SkeletonList(count: 2);
            }
            if (snap.hasError) {
              return const EmptyState(
                icon: Icons.history_outlined,
                title: 'Activity log could not be loaded',
                message:
                    'Check your connection and admin access, then reopen this screen.',
              );
            }
            final docs = snap.data ?? const [];
            if (docs.isEmpty) {
              return const EmptyState(
                icon: Icons.history_outlined,
                title: 'No admin actions yet',
                message:
                    'Bans, verifications, moderation and payment decisions will be recorded here.',
              );
            }
            return Column(
              children: [
                for (final doc in docs)
                  TCard(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.shield_outlined,
                        color: Pal.tealDeep,
                      ),
                      title: Text(
                        adminActionLabel(doc['action'] as String? ?? ''),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        [
                          if ((doc['details'] as String?)?.isNotEmpty == true)
                            '${doc['details']}',
                          if ((doc['targetType'] as String?)?.isNotEmpty ==
                              true)
                            '${doc['targetType']}: ${doc['targetId'] ?? ''}',
                          'by ${doc['adminEmail'] ?? doc['adminId'] ?? 'admin'}',
                          relativeTime(
                            (doc['createdAt'] as Timestamp?)?.toDate(),
                          ),
                        ].where((x) => x.isNotEmpty).join(' · '),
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
