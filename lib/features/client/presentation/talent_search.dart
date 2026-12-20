import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/member_directory.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/member_tile.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class TalentSearchPage extends StatefulWidget {
  const TalentSearchPage({super.key});
  @override
  State<TalentSearchPage> createState() => _TalentSearchPageState();
}

class _TalentSearchPageState extends State<TalentSearchPage> {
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
      title: 'Find your collaborator.',
      subtitle: 'Search emerging talent by skill, semester and budget.',
      tag: 'CLIENT / TALENT',
      children: [
        TCard(
          child: TextField(
            controller: _search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Search talent or skills',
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
        TButton(
          'Advanced filters',
          outline: true,
          icon: Icons.tune,
          onTap: () => Nav.go(context, 'talent_filters'),
        ),
        space,
        StreamBuilder<Map<String, Map<String, dynamic>>>(
          stream: MemberDirectory.watchProfiles(),
          builder: (context, snap) {
            final docs = snap.data ?? const {};
            // Students only, discoverable only (real profile docs).
            final result = s.members.where((m) {
              if (m.blocked) return false;
              if (m.role.isNotEmpty && m.role != 'student') return false;
              if (!m.discoverable) return false;
              final doc = docs[m.uid];
              if (!isDiscoverableStudent(doc)) return false;
              final semester =
                  (doc?['semester'] as num?)?.toInt() ?? m.semester;
              if (semester < s.minSemester) return false;
              final rate = (doc?['rate'] as num?)?.toInt() ?? m.rate;
              if (rate > 0 && rate > s.maxRate) return false;
              if (_query.isEmpty) return true;
              final haystack =
                  '${m.name} ${m.skill} ${doc?['headline'] ?? ''} ${doc?['skills'] ?? ''}'
                      .toLowerCase();
              return haystack.contains(_query.toLowerCase());
            }).toList();
            final filtered =
                _query.isNotEmpty || s.minSemester > 1 || s.maxRate < 40000;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                sectionHeader('${result.length} matching people'),
                if (s.loading && s.members.isEmpty) const SkeletonList(),
                for (final m in result) MemberTile(member: m, doc: docs[m.uid]),
                if (!s.loading && result.isEmpty)
                  EmptyState(
                    icon: Icons.person_search_outlined,
                    title: 'No profiles match',
                    message:
                        'Try a wider budget or semester range, or clear the search.',
                    ctaLabel: filtered ? 'Clear search & filters' : null,
                    onCta: filtered
                        ? () {
                            _search.clear();
                            setState(() => _query = '');
                            s.search = '';
                            s.minSemester = 1;
                            s.maxRate = 40000;
                            s.refresh();
                          }
                        : null,
                  ),
              ],
            );
          },
        ),
        TButton(
          'See talent recommendations',
          onTap: () => Nav.go(context, 'ai_recommendations'),
          icon: Icons.auto_awesome,
        ),
      ],
    );
  }
}
