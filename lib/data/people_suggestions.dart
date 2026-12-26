import '../core/algorithms/network_graph.dart';
import '../features/ai/smart_helper.dart';
import 'member_directory.dart';
import 'store.dart';

/// One ranked "people you may know" suggestion with the honest
/// reasons behind it (mutuals from the follow graph, shared skills,
/// same institute) so the UI never shows an unexplained score.
class PersonSuggestion {
  const PersonSuggestion({
    required this.member,
    required this.score,
    required this.reasons,
    required this.mutualCount,
    required this.sharedSkills,
    required this.sameInstitute,
  });
  final TMember member;
  final int score;
  final List<String> reasons;
  final int mutualCount;
  final List<String> sharedSkills;
  final bool sameInstitute;
}

String _normalizeInstitute(String value) => value
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9 ]+'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

bool _sameInstitute(String a, String b) {
  final x = _normalizeInstitute(a);
  final y = _normalizeInstitute(b);
  if (x.isEmpty || y.isEmpty) return false;
  return x == y || x.contains(y) || y.contains(x);
}

/// Skills-based + institute-based + graph (BFS 2nd-degree) people
/// suggestions over real member profiles.
///
/// Ranking uses a bounded TopK heap: the section only ever shows a
/// handful of people, so we keep the best [limit] in O(n log limit)
/// instead of sorting every member. A HashSet dedupes by uid in
/// O(1) per member (the live member list can briefly contain a
/// stale + fresh copy of the same person while streams merge).
List<PersonSuggestion> suggestPeople({
  required String? myUid,
  required String mySkills,
  required String myUniversity,
  required List<TMember> members,
  required Map<String, Map<String, dynamic>> docs,
  required NetworkGraph graph,
  int limit = 6,
}) {
  // BFS over the follow graph: candidate uid -> mutual count.
  final mutualByUid = <String, int>{
    if (myUid != null)
      for (final s in graph.secondDegreeSuggestions(myUid))
        s.uid: s.mutualCount,
  };

  int rank(PersonSuggestion a, PersonSuggestion b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final byMutuals = b.mutualCount.compareTo(a.mutualCount);
    return byMutuals != 0 ? byMutuals : a.member.name.compareTo(b.member.name);
  }

  final seen = <String>{};
  final top = TopK<PersonSuggestion>(limit, rank);
  for (final m in members) {
    final uid = m.uid;
    if (uid == null || uid == myUid) continue;
    if (!seen.add(uid)) continue; // dedupe, hash lookup
    if (m.blocked || m.connected || m.followingByMe) continue;
    if (m.role.isNotEmpty && m.role != 'student') continue;
    if (!m.discoverable) continue;
    final doc = docs[uid];
    if (!isDiscoverableStudent(doc)) continue;

    final mutuals = mutualByUid[uid] ?? 0;
    final theirSkills =
        '${m.skill} ${doc?['skills'] ?? ''} ${doc?['headline'] ?? ''}';
    final shared = SmartHelper.sharedSkills(mySkills, theirSkills);
    final theirUniversity =
        (doc?['university'] as String?)?.trim().isNotEmpty == true
        ? doc!['university'] as String
        : m.university;
    final sameInstitute = _sameInstitute(myUniversity, theirUniversity);

    // Only suggest when there is a real signal — never pad the
    // section with random people.
    if (mutuals == 0 && shared.isEmpty && !sameInstitute) continue;

    final score =
        (mutuals * 30).clamp(0, 60) +
        (shared.length * 12).clamp(0, 36) +
        (sameInstitute ? 25 : 0) +
        (m.verified ? 4 : 0);
    top.add(
      PersonSuggestion(
        member: m,
        score: score,
        mutualCount: mutuals,
        sharedSkills: shared,
        sameInstitute: sameInstitute,
        reasons: [
          if (mutuals > 0)
            mutuals == 1
                ? '1 mutual connection'
                : '$mutuals mutual connections',
          if (sameInstitute) 'Same institute',
          if (shared.isNotEmpty) 'Shared skills: ${shared.take(3).join(', ')}',
        ],
      ),
    );
  }
  return top.sorted;
}

/// Ranked people search: every query token must match somewhere
/// (name, skills, headline, institute), and stronger matches
/// (name prefix > name > skill > institute) rank first. Sorting is
/// correct here because the user expects the full result list.
List<TMember> rankPeopleSearch({
  required String query,
  required List<TMember> people,
  required Map<String, Map<String, dynamic>> docs,
}) {
  final tokens = SmartHelper.skillTokens(query);
  if (tokens.isEmpty) return people;
  final scored = <(TMember, int)>[];
  final seen = <String>{};
  for (final m in people) {
    final key = m.uid ?? 'id-${m.id}';
    if (!seen.add(key)) continue;
    final doc = docs[m.uid];
    final name = m.name.toLowerCase();
    final skills = '${m.skill} ${doc?['skills'] ?? ''}'.toLowerCase();
    final headline = '${doc?['headline'] ?? ''}'.toLowerCase();
    final institute = '${doc?['university'] ?? ''} ${m.university}'
        .toLowerCase();
    var score = 0;
    var allMatched = true;
    for (final token in tokens) {
      if (name.startsWith(token)) {
        score += 40;
      } else if (name.contains(token)) {
        score += 30;
      } else if (skills.contains(token)) {
        score += 20;
      } else if (headline.contains(token)) {
        score += 12;
      } else if (institute.contains(token)) {
        score += 10;
      } else {
        allMatched = false;
        break;
      }
    }
    if (allMatched) scored.add((m, score));
  }
  scored.sort((a, b) {
    final byScore = b.$2.compareTo(a.$2);
    return byScore != 0 ? byScore : a.$1.name.compareTo(b.$1.name);
  });
  return scored.map((e) => e.$1).toList();
}
