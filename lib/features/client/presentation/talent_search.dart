import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/member_directory.dart';
import '../../../data/store.dart';
import '../../../core/structure.dart';
import '../../../shared/search_match.dart';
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
  final _skill = TextEditingController();
  final _city = TextEditingController();
  String _query = '';
  String _skillQuery = '';
  String _cityQuery = '';

  @override
  void dispose() {
    _search.dispose();
    _skill.dispose();
    _city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TPage(
      title: 'Find your collaborator.',
      subtitle: 'Search students by skill and city, then message or connect.',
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
        Row(
          children: [
            Expanded(
              child: TCard(
                child: TextField(
                  controller: _skill,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.bolt_outlined),
                    hintText: 'Skill (e.g. Flutter)',
                  ),
                  onChanged: (v) => setState(() => _skillQuery = v.trim()),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TCard(
                child: TextField(
                  controller: _city,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.location_city_outlined),
                    hintText: 'City (e.g. Sahiwal)',
                  ),
                  onChanged: (v) => setState(() => _cityQuery = v.trim()),
                ),
              ),
            ),
          ],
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
              final memberSkills =
                  '${doc?['skills'] ?? m.skillsText} ${m.skill}';
              final memberCity =
                  '${doc?['city'] ?? m.city} ${doc?['location'] ?? m.location}';
              if (!talentMatches(
                skills: memberSkills,
                city: memberCity,
                skillQuery: _skillQuery,
                cityQuery: _cityQuery,
              )) {
                return false;
              }
              if (_query.isEmpty) return true;
              return matchesAllWords(
                '${m.name} ${m.skill} ${doc?['headline'] ?? ''} ${doc?['skills'] ?? ''} ${doc?['university'] ?? m.university} ${doc?['degree'] ?? m.degree}',
                _query,
              );
            }).toList();
            final filtered =
                _query.isNotEmpty ||
                _skillQuery.isNotEmpty ||
                _cityQuery.isNotEmpty ||
                s.minSemester > 1 ||
                s.maxRate < 40000;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                sectionHeader('${result.length} matching people'),
                if (s.loading && s.members.isEmpty) const SkeletonList(),
                for (final m in result) ...[
                  MemberTile(member: m, doc: docs[m.uid]),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: TButton(
                            m.connected ? 'Connected' : 'Connect',
                            outline: true,
                            icon: Icons.person_add_alt_1,
                            onTap: () => s.toggleConnection(m),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TButton(
                            'Message',
                            icon: Icons.chat_bubble_outline,
                            onTap: () async {
                              final opened = await TalaashScope.messages(
                                context,
                              ).startChatWith(m);
                              if (!context.mounted) return;
                              if (opened) {
                                Nav.go(context, 'chat_conversation');
                              } else {
                                toast(
                                  context,
                                  'Could not start the conversation. Check your connection and try again.',
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
                            _skill.clear();
                            _city.clear();
                            setState(() {
                              _query = '';
                              _skillQuery = '';
                              _cityQuery = '';
                            });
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
