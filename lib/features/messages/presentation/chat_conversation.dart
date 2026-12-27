import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../calls/presentation/call_buttons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/parity.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../ai/smart_helper.dart';
import '../../product/presentation/product_screens.dart';
import '../../student/domain/linkedin_profile.dart';
import '../../../core/router.dart';

class ChatConversationPage extends StatefulWidget {
  const ChatConversationPage({super.key});
  @override
  State<ChatConversationPage> createState() => _ChatConversationPageState();
}

class _ChatConversationPageState extends State<ChatConversationPage> {
  final controller = TextEditingController();
  final form = GlobalKey<FormState>();
  final scroll = ScrollController();
  int _lastCount = 0;
  bool _sendingAttachment = false;

  @override
  void dispose() {
    controller.dispose();
    scroll.dispose();
    super.dispose();
  }

  /// Latest message visible on open / new message, but never yank
  /// the view while the user is reading older messages.
  void _maybeScrollToBottom(int count) {
    if (count == _lastCount) return;
    final first = _lastCount == 0;
    _lastCount = count;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scroll.hasClients) return;
      final nearBottom =
          scroll.position.maxScrollExtent - scroll.position.pixels < 320;
      if (first || nearBottom) {
        scroll.jumpTo(scroll.position.maxScrollExtent);
      }
    });
  }

  Future<void> _pickAttachment() async {
    final s = TalaashScope.of(context);
    if (!s.canInteract) {
      toast(context, s.verificationBanner);
      return;
    }
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );
    final file = result?.files.firstOrNull;
    if (file == null || file.bytes == null || !mounted) return;
    final ext = (file.extension ?? '').toLowerCase();
    final isPdf = ext == 'pdf';
    final max = isPdf ? 10 * 1024 * 1024 : 5 * 1024 * 1024;
    if (file.size > max) {
      toast(
        context,
        isPdf
            ? 'PDF 10 MB se chhoti rakhein.'
            : 'Photo 5 MB se chhoti rakhein.',
      );
      return;
    }
    setState(() => _sendingAttachment = true);
    try {
      final url = await s.uploadChatAttachment(file.bytes!, file.name);
      if (!mounted) return;
      final error = s.sendAttachmentMessage(
        url: url,
        fileName: file.name,
        type: isPdf ? 'pdf' : 'image',
        size: file.size,
        caption: controller.text.trim(),
      );
      if (error != null) {
        toast(context, error);
      } else {
        controller.clear();
        s.setTyping(false);
      }
    } catch (e) {
      if (mounted) toast(context, '$e');
    } finally {
      if (mounted) setState(() => _sendingAttachment = false);
    }
  }

  String _sizeLabel(int? bytes) {
    if (bytes == null || bytes <= 0) return '';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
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

  void _showDetails() {
    final s = TalaashScope.of(context);
    final otherUid = s.activeChatOtherUid;
    if (otherUid == null) return;
    final member = s.members.where((m) => m.uid == otherUid).firstOrNull;
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: avatar(
                s.activeChatTitle,
                radius: 22,
                photoUrl: member?.photoUrl,
              ),
              title: Text(
                s.activeChatTitle,
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              subtitle: Text(
                [
                  if (presenceLabel(member?.lastActiveAt).isNotEmpty)
                    presenceLabel(member?.lastActiveAt),
                  if (member != null && member.headline.isNotEmpty)
                    member.headline,
                ].join(' · '),
              ),
              trailing: member == null
                  ? null
                  : TextButton(
                      onPressed: () {
                        Navigator.pop(sheet);
                        s.activeMemberId = member.id;
                        Nav.go(context, 'talent_profile');
                      },
                      child: const Text('View profile'),
                    ),
            ),
            const Divider(),
            ListTile(
              leading: Icon(
                s.mutedChatUids.contains(otherUid)
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined,
              ),
              title: Text(
                s.mutedChatUids.contains(otherUid)
                    ? 'Unmute notifications'
                    : 'Mute notifications',
              ),
              onTap: () {
                s.toggleMuteChat(otherUid);
                Navigator.pop(sheet);
                toast(
                  context,
                  s.mutedChatUids.contains(otherUid)
                      ? 'Notifications muted'
                      : 'Notifications unmuted',
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: const Text('Report'),
              onTap: () {
                Navigator.pop(sheet);
                s.fileReport(
                  'Reported from conversation with ${s.activeChatTitle}',
                  targetType: 'user',
                  targetId: otherUid,
                );
                toast(context, 'Report sent. Our team will review it.');
              },
            ),
            ListTile(
              leading: const Icon(Icons.block_outlined),
              title: Text(s.activeChatBlockedByMe ? 'Unblock' : 'Block'),
              onTap: () {
                Navigator.pop(sheet);
                _confirmBlock(s.activeChatBlockedByMe);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFFB3261E),
              ),
              title: const Text(
                'Delete conversation',
                style: TextStyle(color: Color(0xFFB3261E)),
              ),
              subtitle: const Text('Removes it from your inbox only'),
              onTap: () {
                Navigator.pop(sheet);
                s.hideConversation(otherUid);
                toast(context, 'Conversation deleted from your inbox');
                Nav.replace(context, 'messages');
              },
            ),
          ],
        ),
      ),
    );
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
    _maybeScrollToBottom(s.chats.length);
    final otherMember = s.members
        .where((m) => m.uid == s.activeChatOtherUid)
        .firstOrNull;
    final presence = presenceLabel(otherMember?.lastActiveAt);
    return TPage(
      scrollController: scroll,
      title: s.activeChatTitle,
      subtitle: s.activeChatOtherTyping
          ? 'Typing…'
          : presence.isNotEmpty
          ? presence
          : 'Messages are saved to your account',
      tag: 'MESSAGES / CONVERSATION',
      actions: [
        CallButtons(otherUid: s.activeChatOtherUid),
        IconButton(
          tooltip: 'Conversation details',
          onPressed: _showDetails,
          icon: const Icon(Icons.info_outline_rounded),
        ),
      ],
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
                    if (s.chats[i].hasAttachment && !s.chats[i].deleted) ...[
                      if (s.chats[i].isPdf)
                        InkWell(
                          onTap: () => launchUrl(
                            Uri.parse(s.chats[i].attachmentUrl!),
                            mode: LaunchMode.externalApplication,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: context.lilacColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.picture_as_pdf_outlined,
                                  color: Pal.tealDeep,
                                ),
                                const SizedBox(width: 9),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.chats[i].attachmentName ??
                                            'Document.pdf',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        'PDF ${_sizeLabel(s.chats[i].attachmentSize)} · Tap to open / download',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: context.mutedColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.download_outlined, size: 19),
                              ],
                            ),
                          ),
                        )
                      else
                        InkWell(
                          onTap: () => launchUrl(
                            Uri.parse(s.chats[i].attachmentUrl!),
                            mode: LaunchMode.externalApplication,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              s.chats[i].attachmentUrl!,
                              width: 240,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) =>
                                  const Icon(Icons.broken_image_outlined),
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                    ],
                    if (s.chats[i].text.isNotEmpty)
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
                IconButton(
                  tooltip: 'Attach PDF or photo',
                  onPressed: !canSend || _sendingAttachment
                      ? null
                      : _pickAttachment,
                  icon: _sendingAttachment
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.attach_file_rounded),
                ),
                Expanded(
                  child: TextFormField(
                    controller: controller,
                    enabled: canSend,
                    onChanged: (v) => s.setTyping(v.trim().isNotEmpty),
                    maxLength: Limits.message,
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
