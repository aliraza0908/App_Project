import '../core/algorithms/network_graph.dart';
import '../features/ai/smart_helper.dart';
import 'store.dart';

/// Explainable rule-based ranking over real member profiles.
/// This is NOT a remote AI model; it runs on-device over hydrated data.
class TalentMatch {
  const TalentMatch(this.member, this.score, this.explanations);
  final TMember member;
  final int score;
  final List<String> explanations;
}

/// Category keyword sets (HashMap category -> keyword Set). Set
/// membership keeps each candidate check O(keywords), and the same
/// sets drive the explanations so score and reasons never diverge.
const _categoryKeywords = <String, Set<String>>{
  'development': {
    'flutter',
    'dart',
    'development',
    'web',
    'app',
    'firebase',
    'android',
  },
  'design': {'design', 'ui', 'ux', 'figma', 'branding', 'logo'},
  'ai & data': {
    'ai',
    'data',
    'machine',
    'learning',
    'python',
    'chatbot',
    'automation',
  },
  'writing': {'writing', 'copywriting', 'content', 'blog', 'copy'},
  'marketing': {'marketing', 'brand', 'seo', 'social', 'ads'},
};

/// Ranks candidates for [project]. When [limit] is given, a bounded
/// TopK heap (PriorityQueue) keeps only the best matches in
/// O(n log limit) instead of sorting every candidate; without a
/// limit the full sorted ranking is returned. Duplicate uids are
/// deduped with a HashSet so nobody is recommended twice.
List<TalentMatch> recommendTalent(
  TProject project,
  List<TMember> candidates, {
  int? limit,
}) {
  final target = project.category.toLowerCase();
  final budget = project.budget;
  final keywords = _categoryKeywords[target] ?? SmartHelper.skillTokens(target);
  // Tokens from the actual brief, so "Flutter dashboard with
  // Firebase" rewards those exact skills beyond the category.
  final briefTokens = SmartHelper.skillTokens(
    '${project.title} ${project.description}',
  );

  int rank(TalentMatch a, TalentMatch b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final byRating = b.member.ratingAverage.compareTo(a.member.ratingAverage);
    if (byRating != 0) return byRating;
    final rateA = a.member.rate <= 0 ? 1 << 30 : a.member.rate;
    final rateB = b.member.rate <= 0 ? 1 << 30 : b.member.rate;
    return rateA.compareTo(rateB);
  }

  final seen = <String>{};
  final matches = <TalentMatch>[];
  final top = limit == null ? null : TopK<TalentMatch>(limit, rank);

  for (final person in candidates) {
    if (person.blocked) continue;
    final key = person.uid ?? 'id-${person.id}';
    if (!seen.add(key)) continue;

    final skillTokens = SmartHelper.skillTokens(
      '${person.skill} ${person.headline}',
    );
    // Set intersection = matched keywords, linear in the smaller set.
    final categoryHits = keywords.where(skillTokens.contains).toList()..sort();
    final briefHits =
        briefTokens
            .where((t) => t.length > 2 && skillTokens.contains(t))
            .toList()
          ..sort();
    final affordable = person.rate > 0 && person.rate <= budget;
    final semesterFit = person.semester >= 3;

    final explanations = <String>[
      if (categoryHits.isNotEmpty)
        'Relevant ${project.category} skills: ${categoryHits.take(3).join(', ')}',
      if (briefHits.isNotEmpty)
        'Matches your brief: ${briefHits.take(3).join(', ')}',
      if (affordable) 'Within your project budget',
      if (person.ratingCount > 0)
        'Rated ${person.ratingAverage.toStringAsFixed(1)} (${person.ratingCount})',
      if (semesterFit) 'Semester ${person.semester} experience',
      if (person.rate > 0 && !affordable) 'Rate above current budget',
      if (person.rate <= 0) 'Rate not set',
    ];

    var score = 10;
    score += (categoryHits.length * 15).clamp(0, 40);
    score += (briefHits.length * 6).clamp(0, 18);
    if (affordable) score += 18;
    if (semesterFit) score += 6;
    if (person.ratingCount > 0) {
      score += (person.ratingAverage * 2).round().clamp(0, 8);
    }

    final match = TalentMatch(
      person,
      score.clamp(0, 100).toInt(),
      explanations,
    );
    if (top != null) {
      top.add(match);
    } else {
      matches.add(match);
    }
  }

  if (top != null) return top.sorted;
  matches.sort(rank);
  return matches;
}
