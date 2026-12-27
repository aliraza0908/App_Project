import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/student/domain/linkedin_profile.dart'
    show pushRecentSearch;
import '../../data/store.dart';
import '../../core/theme.dart';
import '../search_match.dart';
import 'pieces.dart';
import '../../core/parity.dart';

/// A genuine cross-module search, not a static icon or placeholder page.
class TalaashSearch extends SearchDelegate<void> {
  TalaashSearch(this.store);
  final TalaashStore store;

  static const _recentKey = 'recent_searches';

  Future<List<String>> _recent() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_recentKey) ?? const [];
  }

  Future<void> _saveRecent(String value) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(_recentKey) ?? const [];
    await prefs.setStringList(_recentKey, pushRecentSearch(current, value));
  }

  Future<void> _clearRecent() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_recentKey);
  }

  @override
  String get searchFieldLabel => 'Search people, projects, gigs...';
  @override
  List<Widget> buildActions(BuildContext context) => [
    IconButton(
      tooltip: 'Clear search',
      onPressed: () => query = '',
      icon: const Icon(Icons.clear),
    ),
  ];
  @override
  Widget buildLeading(BuildContext context) => IconButton(
    tooltip: 'Back',
    onPressed: () => close(context, null),
    icon: const Icon(Icons.arrow_back),
  );
  @override
  Widget buildResults(BuildContext context) => _results(context);
  @override
  Widget buildSuggestions(BuildContext context) => _results(context);
  Widget _results(BuildContext context) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return FutureBuilder<List<String>>(
        future: _recent(),
        builder: (context, snap) {
          final recent = snap.data ?? const <String>[];
          if (recent.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: Text('Try “Flutter”, “Design”, or “portfolio”.'),
              ),
            );
          }
          return ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 12, 4),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Recent searches',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await _clearRecent();
                        query = ' ';
                        query = '';
                      },
                      child: const Text('Clear all'),
                    ),
                  ],
                ),
              ),
              for (final item in recent)
                ListTile(
                  leading: const Icon(Icons.history_rounded),
                  title: Text(item),
                  trailing: const Icon(Icons.north_west_rounded, size: 16),
                  onTap: () => query = item,
                ),
            ],
          );
        },
      );
    }
    final people = store.members
        .where(
          (x) =>
              !x.blocked &&
              x.discoverable &&
              !StudentVerification.isPendingCard(
                x.verificationMethod,
                x.verificationStatus,
              ) &&
              matchesAllWords(
                '${x.name} ${x.skill} ${x.company} ${x.university} ${x.role} ${x.username}',
                q,
              ),
        )
        .toList();
    // Real search appearances: people shown in my results count
    // once per searcher per day (dedupe lives in the store).
    if (people.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        store.recordSearchAppearances(people);
      });
    }
    final gigs = store.gigs
        .where(
          (x) =>
              x.ownerId != store.uid &&
              matchesAllWords('${x.title} ${x.category} ${x.description}', q),
        )
        .toList();
    final projects = store.projects
        .where(
          (x) =>
              matchesAllWords('${x.title} ${x.category} ${x.description}', q),
        )
        .toList();
    final posts = store.posts
        .where((x) => matchesAllWords('${x.author} ${x.text}', q))
        .toList();
    void open(String destination, int id) {
      _saveRecent(query);
      if (destination == 'talent_profile') store.activeMemberId = id;
      if (destination == 'gig_details') store.activeGigId = id;
      if (destination == 'project_details') store.activeProjectId = id;
      if (destination == 'post_details') store.activePostId = id;
      final navigator = Navigator.of(context);
      close(context, null);
      navigator.pushNamed('/$destination');
    }

    final items = <Widget>[
      if (people.isNotEmpty) ...[
        const _Header('PEOPLE'),
        for (final x in people)
          ListTile(
            leading: avatar(x.name, radius: 20, photoUrl: x.photoUrl),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Text(x.name, overflow: TextOverflow.ellipsis)),
                if (x.verified) ...[
                  const SizedBox(width: 5),
                  verifiedTick(size: 15),
                ],
              ],
            ),
            subtitle: Text(
              [
                if (x.role.isNotEmpty)
                  x.role == 'client' ? 'Client' : 'Student',
                if (x.company.isNotEmpty) x.company,
                if (x.university.isNotEmpty) x.university,
                if (x.skill.isNotEmpty) x.skill,
              ].join(' · '),
            ),
            onTap: () => open('talent_profile', x.id),
          ),
      ],
      if (gigs.isNotEmpty) ...[
        const _Header('GIGS'),
        for (final x in gigs)
          ListTile(
            leading: const Icon(Icons.grid_view_outlined, color: Pal.purple),
            title: Text(x.title),
            subtitle: Text('PKR ${x.price}'),
            onTap: () => open('gig_details', x.id),
          ),
      ],
      if (projects.isNotEmpty) ...[
        const _Header('PROJECTS'),
        for (final x in projects)
          ListTile(
            leading: const Icon(Icons.work_outline, color: Pal.purple),
            title: Text(x.title),
            subtitle: Text('Budget PKR ${x.budget}'),
            onTap: () => open('project_details', x.id),
          ),
      ],
      if (posts.isNotEmpty) ...[
        const _Header('POSTS'),
        for (final x in posts)
          ListTile(
            leading: const Icon(Icons.article_outlined, color: Pal.purple),
            title: Text(x.author),
            subtitle: Text(
              x.text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => open('post_details', x.id),
          ),
      ],
    ];
    return items.isEmpty
        ? Center(child: Text('No matches for “$query”. Try another keyword.'))
        : ListView(children: items);
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 22, 12, 7),
    child: Text(
      text,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        color: Pal.gold,
        letterSpacing: 1.5,
        fontSize: 11,
      ),
    ),
  );
}
