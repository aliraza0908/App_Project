import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../features/student/domain/linkedin_profile.dart';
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
    final s = TalaashScope.of(context);
    final member = s.members.where((m) => m.uid == thread.otherUid).firstOrNull;
    final presence = presenceLabel(member?.lastActiveAt);
    final activeNow = presence == 'Active now';
    final muted = s.mutedChatUids.contains(thread.otherUid);
    return TCard(
      child: ListTile(
        leading: Stack(
          children: [
            avatar(thread.otherName, photoUrl: member?.photoUrl),
            if (activeNow)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E9E5B),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        ),
        title: Text(
          thread.otherName,
          style: TextStyle(
            fontWeight: unread > 0 ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
        subtitle: Text(
          thread.blocked
              ? 'Blocked'
              : [
                  if (presence.isNotEmpty) presence,
                  thread.lastMessage.isEmpty
                      ? 'Start the conversation'
                      : thread.lastMessage,
                ].join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.normal,
            color: thread.blocked ? Pal.gold : null,
          ),
        ),
        trailing: Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (muted) const Icon(Icons.notifications_off_outlined, size: 17),
            if (unread > 0)
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Pal.tealDeep,
                  shape: BoxShape.circle,
                ),
              ),
            unread > 0
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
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
          ],
        ),
        onTap: () {
          vm.openThread(thread);
          Nav.go(context, 'chat_conversation');
        },
      ),
    );
  }
}
