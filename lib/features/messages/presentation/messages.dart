import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import 'thread_tile.dart';

class MessagesPage extends StatelessWidget {
  const MessagesPage({super.key});
  @override
  Widget build(BuildContext context) {
    final vm = TalaashScope.messages(context);
    final s = TalaashScope.of(context);
    return TPage(
      title: 'Messages',
      subtitle: vm.totalUnread > 0
          ? '${vm.totalUnread} unread message${vm.totalUnread == 1 ? '' : 's'}'
          : 'Good work starts with a conversation.',
      tag: 'STUDENT / INBOX',
      children: [
        for (final thread in vm.threads) ChatThreadTile(thread: thread, vm: vm),
        if (s.loading && vm.threads.isEmpty) const SkeletonList(count: 2),
        if (!s.loading && vm.threads.isEmpty)
          EmptyState(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'No conversations yet',
            message: 'Open a profile from People and tap Message to start one.',
            ctaLabel: 'Discover people',
            onCta: () => Nav.go(context, 'people_discovery'),
          ),
      ],
    );
  }
}
