import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/member_directory.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/member_tile.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class PeopleDiscoveryPage extends StatefulWidget {
  const PeopleDiscoveryPage({super.key});
  @override
  State<PeopleDiscoveryPage> createState() => _PeopleDiscoveryPageState();
}

class _PeopleDiscoveryPageState extends State<PeopleDiscoveryPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TPage(
      title: 'Meet emerging talent',
      subtitle: 'Discover students who share your interests.',
      tag: 'NETWORK / PEOPLE',
      children: [
        TCard(
          child: TextField(
            controller: _search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Search by name or skills',
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
            onChanged: (v) => setState(() => _query = v.trim()),
          ),
        ),
        StreamBuilder<Map<String, Map<String, dynamic>>>(
          stream: MemberDirectory.watchProfiles(),
          builder: (context, snap) {
            final docs = snap.data ?? const {};
            // Students only, discoverable only — enforced on the
            // real profile documents, not just local flags.
            final people = s.members.where((m) {
              if (m.blocked) return false;
              if (m.role.isNotEmpty && m.role != 'student') return false;
              if (!m.discoverable) return false;
              if (!isDiscoverableStudent(docs[m.uid])) return false;
              if (_query.isEmpty) return true;
              final doc = docs[m.uid];
              final haystack =
                  '${m.name} ${m.skill} ${doc?['headline'] ?? ''} ${doc?['skills'] ?? ''}'
                      .toLowerCase();
              return haystack.contains(_query.toLowerCase());
            }).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (s.loading && s.members.isEmpty) const SkeletonList(),
                for (final m in people)
                  MemberTile(
                    member: m,
                    doc: docs[m.uid],
                    trailing: TextButton(
                      onPressed: () => s.toggleConnection(m),
                      child: Text(m.connected ? 'Connected' : 'Connect'),
                    ),
                  ),
                if (!s.loading && people.isEmpty && _query.isNotEmpty)
                  EmptyState(
                    icon: Icons.person_search_outlined,
                    title: 'No one matches "$_query"',
                    message:
                        'Try a different name or skill, or clear the search to see everyone.',
                    ctaLabel: 'Clear search',
                    onCta: () {
                      _search.clear();
                      setState(() => _query = '');
                    },
                  ),
                if (!s.loading && people.isEmpty && _query.isEmpty)
                  const EmptyState(
                    icon: Icons.people_outline,
                    title: 'No other members yet',
                    message:
                        'Invite classmates to join Talaash and grow your network.',
                  ),
              ],
            );
          },
        ),
        TButton(
          'View my connections',
          onTap: () => Nav.go(context, 'connections'),
        ),
      ],
    );
  }
}
