import 'package:flutter/material.dart';
import '../../../core/algorithms/network_graph.dart';
import '../../../core/router.dart';
import '../../../data/member_directory.dart';
import '../../../data/network_repository.dart';
import '../../../data/people_suggestions.dart';
import '../../../data/store.dart';
import '../../../features/ai/smart_helper.dart';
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
  // Cached so rebuilds do not resubscribe the Firestore streams.
  late final _profilesStream = MemberDirectory.watchProfiles();
  late final _graphStream = NetworkRepository.instance.watchGraph();
  String? _queryError;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setQuery(String value) {
    final check = SmartHelper.validateSearchQuery(value);
    setState(() {
      _queryError = check.error;
      _query = check.isValid ? check.cleaned : '';
    });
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Search by name, skills or institute',
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _search.clear();
                            _setQuery('');
                          },
                        ),
                ),
                onChanged: _setQuery,
              ),
              if (_queryError != null) ...[
                const SizedBox(height: 8),
                secondary(_queryError!),
              ],
            ],
          ),
        ),
        StreamBuilder<Map<String, Map<String, dynamic>>>(
          stream: _profilesStream,
          builder: (context, snap) {
            final docs = snap.data ?? const {};
            // Students only, discoverable only — enforced on the
            // real profile documents, not just local flags.
            final eligible = s.members.where((m) {
              if (m.blocked || s.blockedUsers.contains(m.uid)) return false;
              if (m.role.isNotEmpty && m.role != 'student') return false;
              if (!m.discoverable) return false;
              return isDiscoverableStudent(docs[m.uid]);
            }).toList();
            final people = rankPeopleSearch(
              query: _query,
              people: eligible,
              docs: docs,
            );
            return StreamBuilder<NetworkGraph>(
              stream: _graphStream,
              builder: (context, graphSnap) {
                final graph =
                    graphSnap.data ?? NetworkGraph.fromEdges(const []);
                final myDoc = docs[s.uid];
                final suggestions = _query.isEmpty
                    ? suggestPeople(
                        myUid: s.uid,
                        mySkills: s.skills.isNotEmpty
                            ? s.skills
                            : '${myDoc?['skills'] ?? ''}',
                        myUniversity: s.university.isNotEmpty
                            ? s.university
                            : '${myDoc?['university'] ?? ''}',
                        members: eligible,
                        docs: docs,
                        graph: graph,
                      )
                    : const <PersonSuggestion>[];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (s.loading && s.members.isEmpty) const SkeletonList(),
                    if (suggestions.isNotEmpty) ...[
                      sectionHeader('People you may know'),
                      secondary(
                        'From your network, shared skills and institute.',
                      ),
                      const SizedBox(height: 10),
                      for (final suggestion in suggestions) ...[
                        MemberTile(
                          member: suggestion.member,
                          doc: docs[suggestion.member.uid],
                          trailing: TextButton(
                            onPressed: () =>
                                s.toggleConnection(suggestion.member),
                            child: const Text('Connect'),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final reason in suggestion.reasons)
                                tag(reason),
                            ],
                          ),
                        ),
                      ],
                      sectionHeader('All people'),
                    ],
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
                            'Try a different name, skill or institute, or clear the search to see everyone.',
                        ctaLabel: 'Clear search',
                        onCta: () {
                          _search.clear();
                          _setQuery('');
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
            );
          },
        ),
        TButton(
          'Discover companies',
          outline: true,
          icon: Icons.business_outlined,
          onTap: () => Nav.go(context, 'companies'),
        ),
        space,
        TButton(
          'View my connections',
          onTap: () => Nav.go(context, 'connections'),
        ),
      ],
    );
  }
}
