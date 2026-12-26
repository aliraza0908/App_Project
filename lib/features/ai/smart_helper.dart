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
    if (q.isEmpty)
      return const [
        'logo',
        'website',
        'flutter app',
        'video editing',
        'ai chatbot',
      ];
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
    final cleanCategory = category.trim().isEmpty
        ? 'digital services'
        : category.trim();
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

  /// Splits free text into a deduped set of skill tokens.
  /// A Set (hash lookup) is the right structure here: membership
  /// tests during overlap scoring stay O(1) per token.
  static Set<String> skillTokens(String text) => text
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9+#]+'))
      .where((w) => w.length > 1)
      .toSet();

  /// Skills two people share, sorted for stable display. Set
  /// intersection keeps this linear in the smaller skill list.
  static List<String> sharedSkills(String mine, String theirs) {
    final a = skillTokens(mine);
    final b = skillTokens(theirs);
    final smaller = a.length <= b.length ? a : b;
    final larger = identical(smaller, a) ? b : a;
    return smaller.where(larger.contains).toList()..sort();
  }

  /// Validates a chat message before sending: trims, collapses
  /// runaway blank lines, enforces the same 2000-character bound
  /// the Firestore rules enforce, and rejects empty/spammy input
  /// with a message the UI can show as-is.
  static InputCheck validateMessage(String raw) {
    final cleaned = raw
        .trim()
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .replaceAll(RegExp(r'[ \t]{3,}'), '  ');
    if (cleaned.isEmpty) {
      return const InputCheck.invalid('Write a message first.');
    }
    if (cleaned.length > 2000) {
      return const InputCheck.invalid(
        'Message is too long. Keep it under 2000 characters.',
      );
    }
    // One character repeated endlessly is paste spam, not a message.
    if (cleaned.length >= 30 && cleaned.split('').toSet().length == 1) {
      return const InputCheck.invalid(
        'That looks like repeated characters, not a message.',
      );
    }
    return InputCheck.ok(cleaned);
  }

  /// Validates a people/gig search query: bounded length, no
  /// control characters. Empty is valid (means "show everyone").
  static InputCheck validateSearchQuery(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '');
    if (cleaned.length > 80) {
      return const InputCheck.invalid('Search is too long.');
    }
    return InputCheck.ok(cleaned);
  }

  /// Turns a raw backend error into one honest, user-readable line.
  /// Never leaks stack traces or claims a cause we do not know.
  static String friendlyError(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('blocked')) {
      return 'Messaging is blocked between you and this person.';
    }
    if (text.contains('permission-denied') ||
        text.contains('permission_denied')) {
      return 'You do not have permission to do that.';
    }
    if (text.contains('unavailable') ||
        text.contains('network') ||
        text.contains('socket')) {
      return 'Network problem. Check your connection and try again.';
    }
    if (text.contains('resource-exhausted') || text.contains('too many')) {
      return 'Too many requests right now. Wait a moment and try again.';
    }
    if (text.contains('not-found') || text.contains('not_found')) {
      return 'That item no longer exists.';
    }
    if (error is StateError) return error.message;
    if (error is ArgumentError) {
      return error.message?.toString() ?? 'Please check your input.';
    }
    return 'Something went wrong. Please try again.';
  }
}

/// Result of validating one piece of user input before it is sent
/// anywhere. [error] is null when the input is safe to use, and
/// [cleaned] is the normalized text that should actually be sent.
class InputCheck {
  const InputCheck.ok(this.cleaned) : error = null;
  const InputCheck.invalid(this.error) : cleaned = '';
  final String cleaned;
  final String? error;
  bool get isValid => error == null;
}

/// Client-side sliding-window rate limiter (spam guard).
///
/// Keeps the timestamps of the last actions in a queue-like list:
/// entries older than [window] are dropped from the front, so the
/// check is O(expired) amortized instead of rescanning history.
/// This is a UX/abuse guard on the device only — Firestore rules
/// remain the real enforcement layer.
class RateLimiter {
  RateLimiter({
    this.maxActions = 20,
    this.window = const Duration(minutes: 1),
    this.cooldown = const Duration(milliseconds: 700),
  });

  /// At most this many actions inside [window].
  final int maxActions;
  final Duration window;

  /// Minimum gap between two actions (double-tap / paste spam).
  final Duration cooldown;

  final List<DateTime> _stamps = [];

  /// Null when the action may proceed now; otherwise a friendly
  /// message saying how long to wait. Does not record the action —
  /// call [record] only when it actually happens.
  String? check({DateTime? now}) {
    final at = now ?? DateTime.now();
    _prune(at);
    if (_stamps.isNotEmpty && at.difference(_stamps.last) < cooldown) {
      return 'You are sending too fast. Wait a moment and try again.';
    }
    if (_stamps.length >= maxActions) {
      final retryIn = window - at.difference(_stamps.first);
      final seconds = retryIn.inSeconds < 1 ? 1 : retryIn.inSeconds;
      return 'Message limit reached. Try again in about $seconds seconds.';
    }
    return null;
  }

  void record({DateTime? now}) {
    final at = now ?? DateTime.now();
    _prune(at);
    _stamps.add(at);
  }

  /// check + record in one step; returns the error or null.
  String? tryAcquire({DateTime? now}) {
    final error = check(now: now);
    if (error == null) record(now: now);
    return error;
  }

  void _prune(DateTime now) {
    // Timestamps are appended in order, so expired ones sit at the
    // front; remove them in one range delete.
    var expired = 0;
    while (expired < _stamps.length &&
        now.difference(_stamps[expired]) >= window) {
      expired++;
    }
    if (expired > 0) _stamps.removeRange(0, expired);
  }
}
