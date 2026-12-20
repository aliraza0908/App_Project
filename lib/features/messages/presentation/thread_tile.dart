import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import 'messages_view_model.dart';

/// One inbox row: exact unread badge (gold), bold preview while
/// unread, and an honest "Blocked" marker instead of a fake preview.
class ChatThreadTile extends StatelessWidget {
  const ChatThreadTile({super.key, required this.thread, required this.vm});
  final TChatThread thread;
  final MessagesViewModel vm;

  @override
  Widget build(BuildContext context) {
    final unread = thread.unreadCount;
    return TCard(
      child: ListTile(
        leading: avatar(thread.otherName),
        title: Text(
          thread.otherName,
          style: TextStyle(
            fontWeight: unread > 0 ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
        subtitle: Text(
          thread.blocked
              ? 'Blocked'
              : thread.lastMessage.isEmpty
              ? 'Start the conversation'
              : thread.lastMessage,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.normal,
            color: thread.blocked ? Pal.gold : null,
          ),
        ),
        trailing: unread > 0
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  gradient: Pal.goldGradient,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  unread > 99 ? '99+' : '$unread',
                  style: const TextStyle(
                    color: Pal.plumDeep,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              )
            : const Icon(Icons.chevron_right),
        onTap: () {
          vm.openThread(thread);
          Nav.go(context, 'chat_conversation');
        },
      ),
    );
  }
}
