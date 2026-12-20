import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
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

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final order = s.applications
        .where(
          (a) =>
              (a.applicantId == s.activeChatOtherUid ||
                  a.ownerId == s.activeChatOtherUid) &&
              a.docId != null,
        )
        .firstOrNull;
    final canSend = s.activeChatId != null;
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
        if (!canSend)
          TCard(
            child: secondary(
              'This conversation is not open yet. Go back to Messages and open a conversation to send messages.',
            ),
          ),
        if (canSend && s.chats.isEmpty)
          TCard(
            child: secondary(
              'No messages yet. Say hello to start the conversation.',
            ),
          ),
        for (final msg in s.chats)
          Align(
            alignment: msg.mine ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(15),
              constraints: const BoxConstraints(maxWidth: 340),
              decoration: BoxDecoration(
                // Theme-aware bubbles: mine teal-tinted, theirs
                // the card surface — readable in dark mode too.
                color: msg.mine
                    ? Pal.olive.withValues(alpha: context.isDark ? .28 : .18)
                    : context.surfaceColor,
                border: Border.all(color: context.lineColor),
                borderRadius: BorderRadius.circular(17),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(msg.text, style: TextStyle(color: context.inkColor)),
                  const SizedBox(height: 7),
                  Text(
                    msg.time,
                    style: TextStyle(fontSize: 10, color: context.mutedColor),
                  ),
                ],
              ),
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
                    validator: requiredText,
                    decoration: InputDecoration(
                      hintText: canSend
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
                          s.sendMessage(controller.text.trim());
                          controller.clear();
                        },
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
