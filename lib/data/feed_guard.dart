/// Client-side spam prevention + feed filtering for the social feed.
///
/// Deliberately simple and honest: these checks stop accidental
/// duplicates, rapid-fire posting and link dumping from the app.
/// They are not a security boundary — Firestore rules still bound
/// post shape (text 1–2000 chars, author = signed-in user).
library;

/// Minimum gap between two posts by the same user.
const postRateLimit = Duration(seconds: 30);

/// Most links one post may contain.
const maxLinksPerPost = 3;

final _linkPattern = RegExp(r'(https?://|www\.)\S+', caseSensitive: false);

String _normalized(String text) =>
    text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Returns a user-facing error when [text] looks like spam, or null
/// when the post may go ahead. [recentOwnTexts] are the author's own
/// recent post texts (duplicate check); [lastOwnPostAt] drives the
/// rate limit when known. Pass [checkRateLimit] false for edits and
/// for signed-out/local use where no real publish happens.
String? postSpamError(
  String text, {
  Iterable<String> recentOwnTexts = const [],
  DateTime? lastOwnPostAt,
  DateTime? now,
  bool checkRateLimit = true,
}) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return 'Write something before publishing.';
  if (trimmed.length > 2000) {
    return 'Posts can be at most 2000 characters.';
  }
  final mine = _normalized(trimmed);
  for (final other in recentOwnTexts) {
    if (_normalized(other) == mine) {
      return 'You already published this exact post. '
          'Edit it or write something new.';
    }
  }
  final links = _linkPattern.allMatches(trimmed).length;
  if (links > maxLinksPerPost) {
    return 'Too many links in one post (max $maxLinksPerPost). '
        'Share the most useful one.';
  }
  if (checkRateLimit && lastOwnPostAt != null) {
    final at = now ?? DateTime.now();
    final wait = postRateLimit - at.difference(lastOwnPostAt);
    if (wait > Duration.zero) {
      return 'You are posting very fast. '
          'Wait ${wait.inSeconds + 1} seconds and try again.';
    }
  }
  return null;
}

/// Feed filter chips. Role filters use the post's stored authorRole,
/// falling back to the author's live profile role for older posts.
enum FeedFilter { all, students, clients, updates, photos, projects, saved }

extension FeedFilterLabel on FeedFilter {
  String get label => switch (this) {
        FeedFilter.all => 'All',
        FeedFilter.students => 'Students',
        FeedFilter.clients => 'Clients',
        FeedFilter.updates => 'Updates',
        FeedFilter.photos => 'Photos',
        FeedFilter.projects => 'Projects',
        FeedFilter.saved => 'Saved',
      };
}

/// True when a post passes [filter] and the free-text [query]
/// (author, text or kind; every word of a multi-word query must
/// appear somewhere, in any order). [authorRole] is the resolved role for
/// this post ('' when unknown — unknown-role posts only appear
/// under All / kind / Saved, never guessed into Students/Clients).
bool feedPostMatches({
  required String author,
  required String text,
  required String kind,
  required bool saved,
  required String authorRole,
  required FeedFilter filter,
  String query = '',
}) {
  final passesFilter = switch (filter) {
    FeedFilter.all => true,
    FeedFilter.students => authorRole == 'student',
    FeedFilter.clients => authorRole == 'client',
    FeedFilter.updates => kind == 'Update',
    FeedFilter.photos => kind == 'Photo',
    FeedFilter.projects => kind == 'Project',
    FeedFilter.saved => saved,
  };
  if (!passesFilter) return false;
  final words = query
      .trim()
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty);
  final haystack = '$author $text $kind'.toLowerCase();
  return words.every(haystack.contains);
}
