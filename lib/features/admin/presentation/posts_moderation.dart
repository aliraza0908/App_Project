import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../data/platform_config.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import 'admin_log.dart';

class PostsModerationPage extends StatelessWidget {
  const PostsModerationPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TPage(
      title: 'Review posts',
      subtitle: 'Keep conversations constructive and relevant.',
      tag: 'ADMIN / CONTENT',
      children: [
        StreamBuilder<Map<String, bool>>(
          stream: PlatformConfig.watch(),
          builder: (context, snap) {
            if (snap.data?['moderationEnabled'] == false) {
              return const EmptyState(
                icon: Icons.shield_outlined,
                title: 'Moderation tools are off',
                message:
                    'Turn Moderation tools back on in Platform settings to review posts.',
              );
            }
            return Column(
              children: [
                for (final p in s.posts)
                  TCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            avatar(p.author, radius: 17),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                p.author,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            tag(p.kind),
                          ],
                        ),
                        space,
                        Text(p.text),
                        space,
                        TButton(
                          'Remove post',
                          icon: Icons.delete_outline,
                          color: Pal.gold,
                          onTap: () async {
                            final ok = await confirmAction(
                              context,
                              title: 'Remove this post?',
                              message:
                                  'The post by ${p.author} will be permanently deleted.',
                              confirmLabel: 'Remove post',
                            );
                            if (ok) {
                              s.deletePost(p);
                              await AdminLog.record(
                                action: 'remove_post',
                                targetType: 'post',
                                targetId: p.docId ?? '',
                                details: 'Post by ${p.author}',
                              );
                              if (context.mounted) {
                                toast(context, 'Post removed');
                              }
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                if (s.posts.isEmpty)
                  const EmptyState(
                    icon: Icons.article_outlined,
                    title: 'No posts to review',
                    message: 'Posts from the community will appear here.',
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
