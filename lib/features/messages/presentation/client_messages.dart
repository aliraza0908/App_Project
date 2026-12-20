import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import 'thread_tile.dart';

class ClientMessagesPage extends StatelessWidget {
  const ClientMessagesPage({super.key});
  @override
  Widget build(BuildContext context) {
    final vm = TalaashScope.messages(context);
    final s = TalaashScope.of(context);
    return TPage(
      title: 'Client messages',
      subtitle: vm.totalUnread > 0
          ? '${vm.totalUnread} unread message${vm.totalUnread == 1 ? '' : 's'}'
          : 'Keep your hiring conversations organized.',
      tag: 'CLIENT / INBOX',
      children: [
        for (final thread in vm.threads) ChatThreadTile(thread: thread, vm: vm),
        if (s.loading && vm.threads.isEmpty) const SkeletonList(count: 2),
        if (!s.loading && vm.threads.isEmpty)
          EmptyState(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'No conversations yet',
            message: 'Message a student from their talent profile to start.',
            ctaLabel: 'Search talent',
            onCta: () => Nav.go(context, 'talent_search'),
          ),
        TButton(
          'Open hiring workspace',
          outline: true,
          onTap: () => Nav.go(context, 'hiring_workspace'),
        ),
      ],
    );
  }
}
