import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/member_tile.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

/// My connections with search, sort, message and remove —
/// LinkedIn "Manage my network" behaviour on real connection data.
class ConnectionsPage extends StatefulWidget {
  const ConnectionsPage({super.key});
  @override
  State<ConnectionsPage> createState() => _ConnectionsPageState();
}

class _ConnectionsPageState extends State<ConnectionsPage> {
  String _query = '';
  String _sort = 'recent'; // recent | name

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final q = _query.trim().toLowerCase();
    final connected =
        s.members
            .where((m) => m.connected && !m.blocked)
            .where(
              (m) =>
                  q.isEmpty ||
                  m.name.toLowerCase().contains(q) ||
                  m.headline.toLowerCase().contains(q) ||
                  m.university.toLowerCase().contains(q),
            )
            .toList()
          ..sort(
            (a, b) => _sort == 'name'
                ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
                : (b.lastActiveAt ?? DateTime(2000)).compareTo(
                    a.lastActiveAt ?? DateTime(2000),
                  ),
          );
    return TPage(
      title: 'My connections',
      subtitle: 'People who are part of your network.',
      tag: 'STUDENT / CONNECTIONS',
      children: [
        TCard(
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded),
                    hintText: 'Search connections',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              const SizedBox(width: 10),
              DropdownButton<String>(
                value: _sort,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(
                    value: 'recent',
                    child: Text('Recently active'),
                  ),
                  DropdownMenuItem(value: 'name', child: Text('Name A–Z')),
                ],
                onChanged: (v) => setState(() => _sort = v ?? _sort),
              ),
            ],
          ),
        ),
        if (connected.isNotEmpty)
          sectionHeader('${connected.length} connected'),
        for (final m in connected)
          MemberTile(
            member: m,
            trailing: Wrap(
              spacing: 2,
              children: [
                IconButton(
                  tooltip: 'Message ${m.name}',
                  onPressed: () async {
                    final opened = await s.startChatWith(m);
                    if (!context.mounted) return;
                    if (opened) {
                      Nav.go(context, 'chat_conversation');
                    } else {
                      toast(
                        context,
                        s.lastWriteError ?? 'Could not open this conversation.',
                      );
                    }
                  },
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                ),
                PopupMenuButton<String>(
                  tooltip: 'More actions',
                  onSelected: (v) {
                    if (v == 'remove') {
                      s.toggleConnection(m);
                      toast(context, 'Connection removed');
                    } else if (v == 'profile') {
                      s.activeMemberId = m.id;
                      Nav.go(context, 'talent_profile');
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'profile',
                      child: Text('View profile'),
                    ),
                    PopupMenuItem(
                      value: 'remove',
                      child: Text('Remove connection'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (connected.isEmpty)
          EmptyState(
            icon: Icons.people_outline,
            title: q.isEmpty ? 'No connections yet' : 'No matches',
            message: q.isEmpty
                ? 'Discover people and connect to build your network.'
                : 'No connection matches "$_query".',
            ctaLabel: 'Discover people',
            onCta: () => Nav.go(context, 'people_discovery'),
          ),
        TButton(
          'Find people',
          icon: Icons.search,
          onTap: () => Nav.go(context, 'people_discovery'),
        ),
      ],
    );
  }
}
