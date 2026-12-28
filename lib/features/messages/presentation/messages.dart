import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../features/student/domain/linkedin_profile.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import 'thread_tile.dart';

class MessagesPage extends StatelessWidget {
  const MessagesPage({super.key});

  // Opens a searchable picker for starting a conversation; without it, inbox
  // users have no direct path to message someone new.
  void _compose(BuildContext context, TalaashStore s) {
    var query = '';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, setSheetState) {
          final q = query.trim().toLowerCase();
          // Limits results to usable, unblocked accounts and prioritizes
          // connections; skipping these checks can offer invalid recipients.
          final people =
              s.members
                  .where(
                    (m) =>
                        m.uid != null &&
                        !m.blocked &&
                        (q.isEmpty ||
                            m.name.toLowerCase().contains(q) ||
                            m.headline.toLowerCase().contains(q) ||
                            m.university.toLowerCase().contains(q)),
                  )
                  .toList()
                ..sort((a, b) {
                  int rank(TMember m) => m.connected ? 0 : 1;
                  final r = rank(a) - rank(b);
                  return r != 0 ? r : a.name.compareTo(b.name);
                });
          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(sheet).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'New message',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                const SizedBox(height: 10),
                TextField(
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Search people',
                    prefixIcon: Icon(Icons.search_rounded),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setSheetState(() => query = v),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: people.isEmpty
                      ? secondary('No people match your search.')
                      : ListView(
                          shrinkWrap: true,
                          children: [
                            for (final m in people.take(30))
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: avatar(
                                  m.name,
                                  radius: 19,
                                  photoUrl: m.photoUrl,
                                ),
                                title: Text(
                                  m.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  [
                                    if (m.connected) 'Connection',
                                    if (presenceLabel(
                                      m.lastActiveAt,
                                    ).isNotEmpty)
                                      presenceLabel(m.lastActiveAt),
                                    if (m.headline.isNotEmpty) m.headline,
                                  ].join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onTap: () async {
                                  // Waits for chat creation before navigating;
                                  // navigating on failure would open an empty thread.
                                  Navigator.pop(sheet);
                                  final opened = await s.startChatWith(m);
                                  if (!context.mounted) return;
                                  if (opened) {
                                    Nav.go(context, 'chat_conversation');
                                  } else {
                                    toast(context, s.lastWriteError ?? 'Could not open this conversation.');
                                  }
                                },
                              ),
                          ],
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = TalaashScope.messages(context);
    final s = TalaashScope.of(context);
    // Removes locally hidden conversations from the inbox; omitting this filter
    // can resurface threads the user chose to hide.
    final threads = vm.threads
        .where((t) => !s.hiddenChatUids.contains(t.otherUid))
        .toList();
    // Renders unread status, conversation rows, and loading/empty states;
    // missing these states can make a loading inbox look permanently blank.
    return TPage(
      title: 'Messages',
      subtitle: vm.totalUnread > 0
          ? '${vm.totalUnread} unread message${vm.totalUnread == 1 ? '' : 's'}'
          : 'Good work starts with a conversation.',
      tag: 'STUDENT / INBOX',
      actions: [
        IconButton(
          tooltip: 'New message',
          onPressed: () => _compose(context, s),
          icon: const Icon(Icons.edit_square),
        ),
      ],
      children: [
        TButton(
          'New message',
          icon: Icons.edit_square,
          onTap: () => _compose(context, s),
        ),
        space,
        for (final thread in threads) ChatThreadTile(thread: thread, vm: vm),
        if (s.loading && threads.isEmpty) const SkeletonList(count: 2),
        if (!s.loading && threads.isEmpty)
          EmptyState(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'No conversations yet',
            message: 'Tap New message and search for a person to start one.',
            ctaLabel: 'Discover people',
            onCta: () => Nav.go(context, 'people_discovery'),
          ),
      ],
    );
  }
}
