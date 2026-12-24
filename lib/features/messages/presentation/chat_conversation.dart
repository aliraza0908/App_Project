import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../ai/smart_helper.dart';
import '../../product/presentation/product_screens.dart';

class ChatConversationPage extends StatefulWidget {
  const ChatConversationPage({super.key});
  @override
  State<ChatConversationPage> createState() => _ChatConversationPageState();
}

class _ChatConversationPageState extends State<ChatConversationPage> {
  final controller = TextEditingController();
  final form = GlobalKey<FormState>();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(TChat msg) async {
    final vm = TalaashScope.messages(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this message?'),
        content: const Text(
          'It will show as "Message deleted" for both of you.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) vm.deleteMessage(msg);
  }

  Future<void> _confirmBlock(bool blockedByMe) async {
    final vm = TalaashScope.messages(context);
    final name = vm.activeTitle;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(blockedByMe ? 'Unblock $name?' : 'Block $name?'),
        content: Text(
          blockedByMe
              ? 'You will be able to message each other again.'
              : 'Neither of you will be able to send messages in this '
                    'conversation until you unblock.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(blockedByMe ? 'Unblock' : 'Block'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      vm.setBlocked(!blockedByMe);
      toast(context, blockedByMe ? '$name unblocked' : '$name blocked');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final vm = TalaashScope.messages(context);
    final order = s.applications
        .where(
          (a) =>
              (a.applicantId == s.activeChatOtherUid ||
                  a.ownerId == s.activeChatOtherUid) &&
              a.docId != null,
        )
        .firstOrNull;
    final blocked = vm.activeBlocked;
    final blockedByMe = vm.activeBlockedByMe;
    final canSend = s.activeChatId != null && !blocked;
    // "Seen" belongs on my latest message only, like real messengers.
    final lastMineIndex = s.chats.lastIndexWhere((m) => m.mine && !m.deleted);
    return TPage(
      title: s.activeChatTitle,
      subtitle: 'Messages are saved to your account',
      tag: 'MESSAGES / CONVERSATION',
      children: [
        if (order != null)
          MilestonesPanel(
            application: order,
            otherUid: s.activeChatOtherUid ?? '',
          ),
        if (s.activeChatId == null)
          TCard(
            child: secondary(
              'This conversation is not open yet. Go back to Messages and open a conversation to send messages.',
            ),
          ),
        if (blocked)
          TCard(
            color: Pal.lilac,
            child: Row(
              children: [
                const Icon(Icons.block, color: Pal.gold),
                const SizedBox(width: 10),
                Expanded(
                  child: secondary(
                    blockedByMe
                        ? 'You blocked ${s.activeChatTitle}. Messages cannot be sent.'
                        : 'Messaging is blocked in this conversation.',
                  ),
                ),
                if (blockedByMe)
                  TextButton(
                    onPressed: () => _confirmBlock(true),
                    child: const Text('Unblock'),
                  ),
              ],
            ),
          ),
        if (canSend && s.chats.isEmpty)
          TCard(
            child: secondary(
              'No messages yet. Say hello to start the conversation.',
            ),
          ),
        for (var i = 0; i < s.chats.length; i++)
          Align(
            alignment: s.chats[i].mine
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: GestureDetector(
              onLongPress: s.chats[i].mine && !s.chats[i].deleted
                  ? () => _confirmDelete(s.chats[i])
                  : null,
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(15),
                constraints: const BoxConstraints(maxWidth: 340),
                decoration: BoxDecoration(
                  // Theme-aware bubbles: mine teal-tinted, theirs
                  // the card surface — readable in dark mode too.
                  color: s.chats[i].mine
                      ? Pal.olive.withValues(alpha: context.isDark ? .28 : .18)
                      : context.surfaceColor,
                  border: Border.all(color: context.lineColor),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.chats[i].text,
                      style: TextStyle(
                        color: s.chats[i].deleted
                            ? context.mutedColor
                            : context.inkColor,
                        fontStyle: s.chats[i].deleted
                            ? FontStyle.italic
                            : FontStyle.normal,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.chats[i].time,
                          style: TextStyle(
                            fontSize: 10,
                            color: context.mutedColor,
                          ),
                        ),
                        if (i == lastMineIndex && s.chats[i].seenByOther) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.done_all,
                            size: 13,
                            color: Pal.tealDeep,
                          ),
                          const Text(
                            ' Seen',
                            style: TextStyle(
                              fontSize: 10,
                              color: Pal.tealDeep,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        if (s.chats[i].mine && !s.chats[i].deleted) ...[
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () => _confirmDelete(s.chats[i]),
                            child: Icon(
                              Icons.delete_outline,
                              size: 14,
                              color: context.mutedColor,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (s.activeChatOtherTyping && !blocked)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                const Icon(Icons.more_horiz, size: 18, color: Pal.tealDeep),
                const SizedBox(width: 6),
                Text(
                  '${s.activeChatTitle} is typing…',
                  style: const TextStyle(
                    color: Pal.tealDeep,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        TCard(
          child: Form(
            key: form,
            child: Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: controller,
                    enabled: canSend,
                    onChanged: (v) => s.setTyping(v.trim().isNotEmpty),
                    maxLength: 2000,
                    validator: (v) =>
                        SmartHelper.validateMessage(v ?? '').error,
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: blocked
                          ? 'Messaging is blocked'
                          : canSend
                          ? 'Write a message…'
                          : 'Open a conversation first',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: !canSend
                      ? null
                      : () {
                          if (!form.currentState!.validate()) return;
                          final error = vm.send(controller.text);
                          if (error != null) {
                            toast(context, error);
                            return;
                          }
                          controller.clear();
                          s.setTyping(false);
                        },
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
        if (s.activeChatId != null && !blockedByMe)
          TButton(
            'Block ${s.activeChatTitle}',
            outline: true,
            icon: Icons.block,
            onTap: () => _confirmBlock(false),
          ),
      ],
    );
  }
}
