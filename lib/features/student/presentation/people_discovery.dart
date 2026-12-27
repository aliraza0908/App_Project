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
import '../domain/linkedin_profile.dart';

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
  String _tab = 'grow'; // grow | catchup
  String _catchFilter = 'all'; // all | job | birthday | anniversary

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
      title: 'My Network',
      subtitle: 'Grow your network and catch up with connections.',
      tag: 'NETWORK / PEOPLE',
      children: [
        Wrap(
          spacing: 9,
          children: [
            ChoiceChip(
              label: const Text('Grow'),
              selected: _tab == 'grow',
              onSelected: (_) => setState(() => _tab = 'grow'),
            ),
            ChoiceChip(
              label: const Text('Catch up'),
              selected: _tab == 'catchup',
              onSelected: (_) => setState(() => _tab = 'catchup'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_tab == 'catchup') ..._catchUp(context, s),
        if (_tab == 'grow') ...[
          if (s.receivedInvitations.isNotEmpty) ...[
            sectionHeader('Invitations (${s.receivedInvitations.length})'),
            for (final m in s.receivedInvitations)
              MemberTile(
                member: m,
                trailing: Wrap(
                  spacing: 6,
                  children: [
                    OutlinedButton(
                      onPressed: () => s.declineInvitation(m),
                      child: const Text('Ignore'),
                    ),
                    FilledButton(
                      onPressed: () => s.toggleConnection(m),
                      child: const Text('Accept'),
                    ),
                  ],
                ),
              ),
          ],
          if (s.sentInvitations.isNotEmpty) ...[
            sectionHeader('Sent invitations'),
            for (final m in s.sentInvitations)
              MemberTile(
                member: m,
                trailing: OutlinedButton(
                  onPressed: () => s.toggleConnection(m),
                  child: const Text('Withdraw'),
                ),
              ),
          ],
          TButton(
            'Scan profile QR',
            outline: true,
            icon: Icons.qr_code_scanner_outlined,
            onTap: () => Nav.go(context, 'qr_scan'),
          ),
          space,
          TButton(
            'Manage my connections',
            outline: true,
            icon: Icons.people_outline,
            onTap: () => Nav.go(context, 'connections'),
          ),
          space,
        ],
        if (_tab == 'grow')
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
        if (_tab == 'grow')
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
              if (_query.isNotEmpty && people.isNotEmpty) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) s.recordSearchAppearances(people);
                });
              }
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
                        for (final suggestion in suggestions.where(
                          (x) => !s.dismissedPeople.contains(x.member.uid),
                        )) ...[
                          MemberTile(
                            member: suggestion.member,
                            doc: docs[suggestion.member.uid],
                            trailing: Wrap(
                              spacing: 2,
                              children: [
                                TextButton(
                                  onPressed: () =>
                                      s.toggleConnection(suggestion.member),
                                  child: Text(
                                    switch (suggestion.member.connectionState) {
                                      'connected' => 'Connected',
                                      'pending_sent' => 'Pending',
                                      'pending_received' => 'Accept',
                                      _ => 'Connect',
                                    },
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Dismiss suggestion',
                                  onPressed: () =>
                                      s.dismissSuggestion(suggestion.member),
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                ),
                              ],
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
                            child: Text(switch (m.connectionState) {
                              'connected' => 'Connected',
                              'pending_sent' => 'Pending',
                              'pending_received' => 'Accept',
                              _ => 'Connect',
                            }),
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
        if (_tab == 'grow')
          TButton(
            'View my connections',
            onTap: () => Nav.go(context, 'connections'),
          ),
      ],
    );
  }

  /// Catch up: only real signals — affiliation changes in the
  /// last 30 days, opt-in birthdays today, and connection
  /// anniversaries are not tracked (no fake dates), so that
  /// filter honestly shows the empty state.
  List<Widget> _catchUp(BuildContext context, TalaashStore s) {
    final now = DateTime.now();
    final connections = s.members.where((m) => m.connected && !m.blocked);
    final jobChanges = connections
        .where((m) => isRecentJobChange(m.affiliationChangedAt, now: now))
        .toList();
    final birthdays = connections
        .where(
          (m) => isBirthdayToday(
            month: m.birthdayMonth,
            day: m.birthdayDay,
            showBirthday: m.showBirthday,
            now: now,
          ),
        )
        .toList();
    Widget congratsTile(TMember m, String line, String message) => MemberTile(
      member: m,
      trailing: OutlinedButton.icon(
        onPressed: () async {
          final opened = await s.startChatWith(m);
          if (!opened) {
            if (context.mounted) {
              toast(
                context,
                s.lastWriteError ?? 'Could not open this conversation.',
              );
            }
            return;
          }
          final error = await s.sendMessage(message);
          if (context.mounted) {
            toast(context, error ?? 'Message sent to ${m.name}');
          }
        },
        icon: const Icon(Icons.celebration_outlined, size: 16),
        label: const Text('Congrats'),
      ),
    );
    final showJob = _catchFilter == 'all' || _catchFilter == 'job';
    final showBirthday = _catchFilter == 'all' || _catchFilter == 'birthday';
    return [
      Wrap(
        spacing: 9,
        children: [
          for (final (value, label) in [
            ('all', 'All'),
            ('job', 'Job changes'),
            ('birthday', 'Birthdays'),
            ('anniversary', 'Anniversaries'),
          ])
            ChoiceChip(
              label: Text(label),
              selected: _catchFilter == value,
              onSelected: (_) => setState(() => _catchFilter = value),
            ),
        ],
      ),
      const SizedBox(height: 14),
      if (showJob && jobChanges.isNotEmpty) ...[
        sectionHeader('Job changes'),
        for (final m in jobChanges)
          congratsTile(
            m,
            'New role',
            'Congratulations on the new role, ${m.name.split(' ').first}!',
          ),
      ],
      if (showBirthday && birthdays.isNotEmpty) ...[
        sectionHeader('Birthdays today'),
        for (final m in birthdays)
          congratsTile(
            m,
            'Birthday',
            'Happy birthday, ${m.name.split(' ').first}!',
          ),
      ],
      if ((showJob && jobChanges.isEmpty && _catchFilter == 'job') ||
          (showBirthday && birthdays.isEmpty && _catchFilter == 'birthday') ||
          _catchFilter == 'anniversary' ||
          (_catchFilter == 'all' && jobChanges.isEmpty && birthdays.isEmpty))
        EmptyState(
          icon: Icons.celebration_outlined,
          title: 'Nothing to catch up on',
          message: _catchFilter == 'anniversary'
              ? 'Connection anniversaries appear here once Talaash has a full year of connection history.'
              : 'Job changes and birthdays from your connections will appear here. Birthdays only show when a connection shares theirs.',
        ),
      TCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            tTitle('Your birthday', size: 17),
            const SizedBox(height: 6),
            secondary(
              s.showBirthday && s.birthdayMonth != null
                  ? 'Shared with connections: ${s.birthdayDay}/${s.birthdayMonth} (day/month only).'
                  : 'Not shared. Connections only see your birthday if you opt in.',
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 9,
              children: [
                OutlinedButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      firstDate: DateTime(1950),
                      lastDate: DateTime.now(),
                      initialDate: DateTime(2000, 1, 1),
                      helpText: 'Pick your birthday (year stays private)',
                    );
                    if (picked == null) return;
                    s.setBirthday(
                      month: picked.month,
                      day: picked.day,
                      show: true,
                    );
                    if (context.mounted) {
                      toast(context, 'Birthday shared with connections');
                    }
                  },
                  child: const Text('Share my birthday'),
                ),
                if (s.showBirthday)
                  TextButton(
                    onPressed: () => s.setBirthday(show: false),
                    child: const Text('Stop sharing'),
                  ),
              ],
            ),
          ],
        ),
      ),
    ];
  }
}
