import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../data/report_repository.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import 'admin_log.dart';
import 'ban_actions.dart';

class ReportsCenterPage extends StatelessWidget {
  const ReportsCenterPage({super.key});

  void _detail(BuildContext context, Map<String, dynamic> doc) {
    final created = (doc['createdAt'] as Timestamp?)?.toDate();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              doc['topic'] as String? ?? 'Report',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Text(
              'Status: ${doc['resolved'] == true ? 'Resolved' : 'Needs review'}',
            ),
            if ((doc['targetType'] as String?)?.isNotEmpty == true)
              Text('Target type: ${doc['targetType']}'),
            if ((doc['targetId'] as String?)?.isNotEmpty == true)
              SelectableText('Target ID: ${doc['targetId']}'),
            if ((doc['reason'] as String?)?.isNotEmpty == true)
              Text('Reason: ${doc['reason']}'),
            if ((doc['reporterId'] as String?)?.isNotEmpty == true)
              SelectableText('Reporter ID: ${doc['reporterId']}'),
            if (created != null)
              Text(
                'Filed: ${created.day}/${created.month}/${created.year} · ${relativeTime(created)}',
              ),
            SelectableText('Report ID: ${doc['_id']}'),
          ],
        ),
        actions: [
          if (doc['targetType'] == 'post' &&
              (doc['targetId'] as String?)?.isNotEmpty == true)
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final ok = await confirmAction(
                  context,
                  title: 'Remove reported post?',
                  message: 'The reported post will be permanently deleted.',
                  confirmLabel: 'Remove post',
                );
                if (!ok || !context.mounted) return;
                try {
                  await FirebaseFirestore.instance
                      .collection('posts')
                      .doc(doc['targetId'] as String)
                      .delete();
                  await AdminLog.record(
                    action: 'remove_post',
                    targetType: 'post',
                    targetId: doc['targetId'] as String,
                    details: 'Removed from report ${doc['_id']}',
                  );
                  if (context.mounted) toast(context, 'Post removed');
                } catch (_) {
                  if (context.mounted) {
                    toast(context, 'Could not remove the post.');
                  }
                }
              },
              child: const Text('Remove reported post'),
            ),
          if (doc['targetType'] == 'user' &&
              (doc['targetId'] as String?)?.isNotEmpty == true)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                setUserBanned(
                  context,
                  uid: doc['targetId'] as String,
                  name: 'the reported user',
                  banned: true,
                );
              },
              child: const Text('Ban reported user'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TPage(
      title: 'Safety reports',
      subtitle: 'Track review outcomes and resolve reports.',
      tag: 'ADMIN / REPORTS',
      children: [
        StreamBuilder<List<Map<String, dynamic>>>(
          stream: ReportRepository().watchReports(),
          builder: (context, snap) {
            if (!snap.hasData && !snap.hasError) {
              return const SkeletonList(count: 2);
            }
            // Fall back to the store list if the stream is blocked.
            final docs =
                snap.data ??
                [
                  for (final r in s.reports)
                    {
                      '_id': r.docId ?? '${r.id}',
                      'topic': r.topic,
                      'resolved': r.resolved,
                      'reporterId': r.reporterId ?? '',
                      'targetType': r.targetType,
                      'targetId': r.targetId,
                    },
                ];
            if (docs.isEmpty) {
              return const EmptyState(
                icon: Icons.flag_outlined,
                title: 'No reports filed',
                message:
                    'When users report content, it will appear here for review.',
              );
            }
            return Column(
              children: [
                for (final doc in docs)
                  TCard(
                    child: ListTile(
                      leading: const Icon(Icons.flag_outlined, color: Pal.gold),
                      title: Text(doc['topic'] as String? ?? 'Report'),
                      subtitle: Text(
                        [
                          doc['resolved'] == true ? 'Resolved' : 'Needs review',
                          if ((doc['targetType'] as String?)?.isNotEmpty ==
                              true)
                            '${doc['targetType']}',
                          relativeTime(
                            (doc['createdAt'] as Timestamp?)?.toDate(),
                          ),
                        ].where((x) => x.isNotEmpty).join(' · '),
                      ),
                      trailing: TextButton(
                        onPressed: () async {
                          final resolved = doc['resolved'] == true;
                          final ok = await confirmAction(
                            context,
                            title: resolved
                                ? 'Reopen this report?'
                                : 'Resolve this report?',
                            message: resolved
                                ? 'The report will go back to Needs review.'
                                : 'Mark this report as reviewed and resolved.',
                            confirmLabel: resolved ? 'Reopen' : 'Resolve',
                            destructive: false,
                          );
                          if (!ok || !context.mounted) return;
                          final match = s.reports
                              .where((r) => r.docId == doc['_id'])
                              .firstOrNull;
                          if (match != null) {
                            s.toggleReport(match);
                            await AdminLog.record(
                              action: resolved
                                  ? 'reopen_report'
                                  : 'resolve_report',
                              targetType: 'report',
                              targetId: '${doc['_id']}',
                              details: doc['topic'] as String? ?? '',
                            );
                            if (!context.mounted) return;
                            toast(
                              context,
                              resolved ? 'Report reopened' : 'Report resolved',
                            );
                          } else {
                            try {
                              await ReportRepository().setResolved(
                                '${doc['_id']}',
                                !resolved,
                              );
                              await AdminLog.record(
                                action: resolved
                                    ? 'reopen_report'
                                    : 'resolve_report',
                                targetType: 'report',
                                targetId: '${doc['_id']}',
                                details: doc['topic'] as String? ?? '',
                              );
                              if (context.mounted) {
                                toast(
                                  context,
                                  resolved
                                      ? 'Report reopened'
                                      : 'Report resolved',
                                );
                              }
                            } catch (_) {
                              if (context.mounted) {
                                toast(
                                  context,
                                  'Could not update the report. Please try again.',
                                );
                              }
                            }
                          }
                        },
                        child: Text(
                          doc['resolved'] == true ? 'Reopen' : 'Resolve',
                        ),
                      ),
                      onTap: () => _detail(context, doc),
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
