/// On-device smart helpers for Talaash.
///
/// Honest scope: these are transparent, rule-based helpers that run
/// entirely on the device — no API key, no network, no model. They are
/// labelled "Smart (on-device)" in the UI, never as cloud AI.
class SmartHelper {
  static const _synonyms = <String, List<String>>{
    'logo': ['branding', 'design', 'identity'],
    'website': ['web', 'development', 'landing page'],
    'app': ['mobile', 'flutter', 'android'],
    'video': ['editing', 'reels', 'animation'],
    'writing': ['content', 'copywriting', 'blog'],
    'ai': ['chatbot', 'automation', 'machine learning'],
    'data': ['analysis', 'excel', 'dashboard'],
    'marketing': ['social media', 'ads', 'seo'],
  };

  /// Extra search terms for a query, so "logo" also finds branding gigs.
  static List<String> searchSuggestions(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const ['logo', 'website', 'flutter app', 'video editing', 'ai chatbot'];
    final out = <String>{};
    _synonyms.forEach((key, values) {
      if (key.contains(q) || q.contains(key)) out.addAll(values);
      for (final v in values) {
        if (v.contains(q)) out.add(key);
      }
    });
    out.remove(q);
    return out.take(5).toList();
  }

  /// Turns a short title/category into a professional gig description
  /// the student can edit. Deterministic template, clearly labelled.
  static String gigDescription({
    required String title,
    required String category,
    String existing = '',
    String skills = '',
  }) {
    final cleanTitle = title.trim().isEmpty ? 'this service' : title.trim();
    final cleanCategory = category.trim().isEmpty ? 'digital services' : category.trim();
    final skillLine = skills.trim().isEmpty
        ? ''
        : ' My strengths include ${skills.trim()}.';
    final base = existing.trim();
    final intro = base.length >= 40
        ? base
        : 'I offer $cleanTitle as a professional $cleanCategory service for students, startups and small businesses.$skillLine';
    return '$intro\n\n'
        'What you get:\n'
        '• Clear communication from start to delivery\n'
        '• Work delivered on the agreed timeline\n'
        '• Revisions until the result matches the brief\n\n'
        'Message me with your requirements and I will confirm the scope before we start.';
  }

  /// 0–100 match between a gig's text and the user's skills, with the
  /// matched words so the UI can explain the score.
  static ({int score, List<String> matched}) matchScore({
    required String gigText,
    required String skills,
  }) {
    final words = skills
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9+#]+'))
        .where((w) => w.length > 2)
        .toSet();
    if (words.isEmpty) return (score: 0, matched: const []);
    final text = gigText.toLowerCase();
    final matched = words.where(text.contains).toList()..sort();
    final score = (matched.length / words.length * 100).round().clamp(0, 100);
    return (score: score, matched: matched);
  }
}
