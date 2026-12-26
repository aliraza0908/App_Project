import 'dart:convert';
import 'dart:typed_data';

import '../../../shared/models/app_entities.dart';

/// LinkedIn-style profile + home-feed rules, kept pure so the UI,
/// the store and the tests all share one definition: public
/// username/URL, "Open to" options, contact-info privacy, feed
/// tabs/sort, dashboard numbers and the profile-as-PDF CV.
/// Nothing here invents data — every number comes from a real
/// counter or a real post.

/// Public profile host (the live Talaash web app).
const String talaashPublicHost = 'talaash.microx.tech';

/// Usernames that would collide with app routes / brand words.
const Set<String> reservedUsernames = {
  'admin',
  'talaash',
  'microx',
  'support',
  'help',
  'login',
  'signup',
  'sign-in',
  'sign-up',
  'home',
  'feed',
  'network',
  'opportunities',
  'messaging',
  'notifications',
  'me',
  'profile',
  'in',
  'company',
  'companies',
  'gigs',
  'jobs',
  'settings',
  'search',
};

final RegExp _usernamePattern = RegExp(r'^[a-z0-9][a-z0-9-]{2,29}$');

/// Lowercase, trimmed username as stored on users/{uid}.username.
String normalizeUsername(String raw) => raw.trim().toLowerCase();

/// Error text for an invalid username, or null when it is usable.
/// Empty is allowed (username is optional) and returns null.
String? usernameError(String raw) {
  final value = normalizeUsername(raw);
  if (value.isEmpty) return null;
  if (value.length < 3) return 'Username must be at least 3 characters.';
  if (value.length > 30) return 'Username must be 30 characters or fewer.';
  if (!_usernamePattern.hasMatch(value)) {
    return 'Use lowercase letters, numbers and hyphens only, '
        'starting with a letter or number.';
  }
  if (value.endsWith('-') || value.contains('--')) {
    return 'Username cannot end with a hyphen or contain "--".';
  }
  if (reservedUsernames.contains(value)) {
    return 'That username is reserved. Please choose another.';
  }
  return null;
}

bool isValidUsername(String raw) =>
    normalizeUsername(raw).isNotEmpty && usernameError(raw) == null;

/// Suggested username from a display name ("Ali Raza" -> "ali-raza"),
/// '' when nothing usable remains. A suggestion only — the user
/// still confirms it and uniqueness is checked on save.
String suggestUsername(String name) {
  final slug = name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  if (slug.length < 3) return '';
  return slug.length > 30
      ? slug.substring(0, 30).replaceAll(RegExp(r'-+$'), '')
      : slug;
}

/// Public URL for a profile: talaash.microx.tech/in/username.
/// Without a username the uid form is used so the link always
/// resolves to the same person; '' when neither is known.
String publicProfileUrl({String username = '', String? uid}) {
  final user = normalizeUsername(username);
  if (isValidUsername(user)) return 'https://$talaashPublicHost/in/$user';
  if (uid != null && uid.isNotEmpty) {
    return 'https://$talaashPublicHost/in/$uid';
  }
  return '';
}

/// "Open to" choices, LinkedIn-style. Stored on users/{uid}.openTo
/// as these exact strings; the toggle is openToWork (bool).
const List<String> openToOptions = [
  'Internships',
  'Freelance gigs',
  'Part-time roles',
  'Full-time roles',
  'Mentorship',
  'Collaboration',
];

/// Only known options survive a read/write round-trip.
List<String> sanitizeOpenTo(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final option in openToOptions)
      if (raw.contains(option)) option,
  ];
}

/// Who may see contact info (email / phone) on a profile.
/// Stored on users/{uid}.contactPrivacy.
enum ContactPrivacy {
  everyone('everyone', 'Everyone on Talaash'),
  connections('connections', 'My connections only'),
  onlyMe('only_me', 'Only me');

  const ContactPrivacy(this.value, this.label);
  final String value;
  final String label;

  static ContactPrivacy fromValue(Object? raw) => switch (raw) {
    'everyone' => ContactPrivacy.everyone,
    'only_me' => ContactPrivacy.onlyMe,
    // Default is connections-only: contact details are never public
    // unless the owner explicitly chose "everyone".
    _ => ContactPrivacy.connections,
  };
}

/// True when [viewerIsOwner] / [viewerIsConnection] may see the
/// contact details under [privacy].
bool canSeeContact(
  ContactPrivacy privacy, {
  required bool viewerIsOwner,
  required bool viewerIsConnection,
}) {
  if (viewerIsOwner) return true;
  return switch (privacy) {
    ContactPrivacy.everyone => true,
    ContactPrivacy.connections => viewerIsConnection,
    ContactPrivacy.onlyMe => false,
  };
}

/// Home feed tabs: For you (everything, ranked) vs Network (only
/// people I follow or am connected with, plus my own posts).
enum FeedTab { forYou, network }

/// Feed sort: Top (engagement + recency) or Recent (newest first).
enum FeedSort { top, recent }

/// Engagement score for Top sort. Recency decays over ~3 days so a
/// fresh post can still outrank an old popular one.
double feedTopScore(TPost post, {DateTime? now}) {
  final engagement =
      post.likes * 3 + post.comments.length * 5 + post.reposts * 4;
  final created = post.createdAt;
  if (created == null) return engagement.toDouble();
  final ageHours = (now ?? DateTime.now()).difference(created).inMinutes / 60.0;
  final recency = ageHours <= 0 ? 24.0 : (24.0 - ageHours / 3).clamp(0.0, 24.0);
  return engagement + recency;
}

/// Sorted copy of [posts]; the input list is never mutated.
/// Recent: createdAt desc (posts without a timestamp keep their
/// relative order at the end). Top: [feedTopScore] desc, ties by
/// recency.
List<TPost> sortFeedPosts(List<TPost> posts, FeedSort sort, {DateTime? now}) {
  final indexed = [for (var i = 0; i < posts.length; i++) (i, posts[i])];
  int byRecent((int, TPost) a, (int, TPost) b) {
    final at = a.$2.createdAt, bt = b.$2.createdAt;
    if (at != null && bt != null) {
      final byTime = bt.compareTo(at);
      if (byTime != 0) return byTime;
    } else if (at != null) {
      return -1;
    } else if (bt != null) {
      return 1;
    }
    return a.$1.compareTo(b.$1);
  }

  if (sort == FeedSort.recent) {
    indexed.sort(byRecent);
  } else {
    indexed.sort((a, b) {
      final byScore = feedTopScore(
        b.$2,
        now: now,
      ).compareTo(feedTopScore(a.$2, now: now));
      return byScore != 0 ? byScore : byRecent(a, b);
    });
  }
  return [for (final entry in indexed) entry.$2];
}

/// Network-tab filter: my own posts plus posts by people I follow
/// or am connected with. [networkUids] is the union of both sets.
List<TPost> networkFeedPosts(
  List<TPost> posts, {
  required String? myUid,
  required Set<String> networkUids,
}) => [
  for (final post in posts)
    if (post.ownerId != null &&
        (post.ownerId == myUid || networkUids.contains(post.ownerId)))
      post,
];

/// Private dashboard numbers (owner-only card). All real:
/// profileViews + searchAppearances are denormalized counters on
/// users/{uid} moved +1 by other users (rules-enforced);
/// postImpressions is the sum of my posts' impression counters,
/// each moved +1 once per viewer session by someone else.
class ProfileDashboard {
  const ProfileDashboard({
    required this.profileViews,
    required this.postImpressions,
    required this.searchAppearances,
  });
  final int profileViews;
  final int postImpressions;
  final int searchAppearances;

  bool get hasAny =>
      profileViews > 0 || postImpressions > 0 || searchAppearances > 0;
}

ProfileDashboard dashboardFor({
  required int profileViews,
  required int searchAppearances,
  required Iterable<TPost> myPosts,
}) => ProfileDashboard(
  profileViews: profileViews < 0 ? 0 : profileViews,
  searchAppearances: searchAppearances < 0 ? 0 : searchAppearances,
  postImpressions: myPosts.fold(
    0,
    (sum, post) => sum + (post.impressions < 0 ? 0 : post.impressions),
  ),
);

/// One "Suggested for you" prompt on the own profile, derived only
/// from what is actually missing — never shown for filled sections.
class ProfilePrompt {
  const ProfilePrompt(this.title, this.body, this.actionLabel);
  final String title;
  final String body;
  final String actionLabel;
}

List<ProfilePrompt> suggestedPrompts({
  required bool hasPhoto,
  required bool hasCover,
  required bool hasHeadline,
  required bool hasAbout,
  required bool hasUsername,
  required bool openToWork,
  required bool hasServices,
  required bool hasExperience,
}) => [
  if (!hasPhoto)
    const ProfilePrompt(
      'Add a profile photo',
      'Profiles with a photo get noticed first in search and feed.',
      'Add photo',
    ),
  if (!hasCover)
    const ProfilePrompt(
      'Add a cover banner',
      'Replace the default Talaash banner with your own image.',
      'Add cover',
    ),
  if (!hasHeadline)
    const ProfilePrompt(
      'Write a headline',
      'One line under your name: what you build and what you want.',
      'Add headline',
    ),
  if (!hasAbout)
    const ProfilePrompt(
      'Tell your story in About',
      'Who you are, what you have built, what you are looking for.',
      'Add About',
    ),
  if (!hasUsername)
    const ProfilePrompt(
      'Claim your public URL',
      'Pick a username so your profile link is easy to share.',
      'Set username',
    ),
  if (!openToWork)
    const ProfilePrompt(
      'Show you are open to work',
      'Turn on Open to so clients know you are available.',
      'Turn on',
    ),
  if (!hasServices)
    const ProfilePrompt(
      'List your services',
      'Services tell clients exactly what they can hire you for.',
      'Add services',
    ),
  if (!hasExperience)
    const ProfilePrompt(
      'Add experience',
      'Internships and roles build trust before the first order.',
      'Add experience',
    ),
];

/// Interests are free-text tags (companies, topics, societies),
/// stored as users/{uid}.interests; following people/companies is
/// shown from the real follows graph, not from this list.
List<String> parseInterests(String text) {
  final seen = <String>{};
  final out = <String>[];
  for (final part in text.split(RegExp(r'[,\n]'))) {
    final value = part.trim();
    if (value.isEmpty || value.length > 60) continue;
    if (seen.add(value.toLowerCase())) out.add(value);
    if (out.length >= 20) break;
  }
  return out;
}

List<String> interestsFrom(Object? raw) {
  if (raw is List) {
    return parseInterests(raw.map((e) => '$e').join(','));
  }
  if (raw is String) return parseInterests(raw);
  return const [];
}

/// Plain-text CV built from the real profile fields (share/copy).
String profileCvText({
  required String name,
  String headline = '',
  String location = '',
  String publicUrl = '',
  String about = '',
  String university = '',
  String degree = '',
  String skills = '',
  List<ProfileEntry> services = const [],
  List<ProfileEntry> experience = const [],
  List<ProfileEntry> education = const [],
  List<ProfileEntry> certificates = const [],
  List<ProfileEntry> projects = const [],
  List<String> interests = const [],
}) {
  String section(String title, List<ProfileEntry> entries) => entries.isEmpty
      ? ''
      : '$title\n${entries.map((e) => '- ${[e.title, e.detail, e.year].where((x) => x.trim().isNotEmpty).join(' · ')}').join('\n')}';
  final study = [
    degree.trim(),
    university.trim(),
  ].where((x) => x.isNotEmpty).join(' · ');
  final lines = <String>[
    name.trim(),
    if (headline.trim().isNotEmpty) headline.trim(),
    if (location.trim().isNotEmpty) location.trim(),
    if (publicUrl.isNotEmpty) publicUrl,
    if (study.isNotEmpty) study,
    if (about.trim().isNotEmpty) '\nAbout\n${about.trim()}',
    if (skills.trim().isNotEmpty) '\nSkills\n${skills.trim()}',
    if (section('Services', services).isNotEmpty)
      '\n${section('Services', services)}',
    if (section('Experience', experience).isNotEmpty)
      '\n${section('Experience', experience)}',
    if (section('Education', education).isNotEmpty)
      '\n${section('Education', education)}',
    if (section('Licenses & certifications', certificates).isNotEmpty)
      '\n${section('Licenses & certifications', certificates)}',
    if (section('Projects', projects).isNotEmpty)
      '\n${section('Projects', projects)}',
    if (interests.isNotEmpty) '\nInterests\n${interests.join(', ')}',
  ];
  return lines.join('\n');
}

/// Minimal, dependency-free PDF writer for "Save profile as PDF":
/// one Helvetica text flow, wrapped and paginated. Returns real
/// PDF bytes (starts with %PDF) the caller saves/shares via the
/// platform file dialog.
Uint8List profileCvPdf(String cvText) {
  const linesPerPage = 46;
  const maxChars = 92;
  final wrapped = <String>[];
  for (final rawLine in cvText.split('\n')) {
    var line = rawLine.trimRight();
    if (line.isEmpty) {
      wrapped.add('');
      continue;
    }
    while (line.length > maxChars) {
      var cut = line.lastIndexOf(' ', maxChars);
      if (cut <= 0) cut = maxChars;
      wrapped.add(line.substring(0, cut).trimRight());
      line = line.substring(cut).trimLeft();
    }
    wrapped.add(line);
  }
  if (wrapped.isEmpty) wrapped.add('Talaash profile');

  String escape(String s) => s
      .replaceAll('\\', r'\\')
      .replaceAll('(', r'\(')
      .replaceAll(')', r'\)')
      // Helvetica core font is Latin-1; drop anything outside it.
      .replaceAll(RegExp(r'[^\x20-\x7E]'), '-');

  final pages = <List<String>>[
    for (var i = 0; i < wrapped.length; i += linesPerPage)
      wrapped.sublist(
        i,
        i + linesPerPage > wrapped.length ? wrapped.length : i + linesPerPage,
      ),
  ];

  // Object layout: 1 catalog, 2 pages, 3 font, then per page a
  // page object + a content object.
  final objects = <String>[];
  final pageIds = [for (var i = 0; i < pages.length; i++) 4 + i * 2];
  objects.add('<< /Type /Catalog /Pages 2 0 R >>');
  objects.add(
    '<< /Type /Pages /Kids [${pageIds.map((id) => '$id 0 R').join(' ')}] '
    '/Count ${pages.length} >>',
  );
  objects.add('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>');
  for (var i = 0; i < pages.length; i++) {
    final contentId = pageIds[i] + 1;
    objects.add(
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] '
      '/Resources << /Font << /F1 3 0 R >> >> /Contents $contentId 0 R >>',
    );
    final stream = StringBuffer('BT /F1 11 Tf 48 794 Td 15 TL\n');
    for (final line in pages[i]) {
      stream.writeln('(${escape(line)}) Tj T*');
    }
    stream.write('ET');
    final body = stream.toString();
    objects.add('<< /Length ${body.length} >>\nstream\n$body\nendstream');
  }

  final out = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(out.length);
    out.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
  }
  final xrefAt = out.length;
  out.write('xref\n0 ${objects.length + 1}\n');
  out.write('0000000000 65535 f \n');
  for (final offset in offsets) {
    out.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  out.write(
    'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n'
    'startxref\n$xrefAt\n%%EOF',
  );
  return Uint8List.fromList(ascii.encode(out.toString()));
}

/// Post reactions (LinkedIn-style). 'like' is the default tap;
/// long-press opens the picker. Stored per user in
/// posts/{id}.reactions {uid: type}; likedBy/likes stay in sync.
const List<(String, String)> postReactions = [
  ('like', 'Like'),
  ('celebrate', 'Celebrate'),
  ('support', 'Support'),
  ('love', 'Love'),
  ('insightful', 'Insightful'),
  ('funny', 'Funny'),
];

String reactionLabel(String? type) => switch (type) {
  'celebrate' => 'Celebrate',
  'support' => 'Support',
  'love' => 'Love',
  'insightful' => 'Insightful',
  'funny' => 'Funny',
  _ => 'Like',
};

/// Reaction counts by type from the real reactions map.
Map<String, int> reactionCounts(Map<String, String> reactions) {
  final counts = <String, int>{};
  for (final type in reactions.values) {
    counts[type] = (counts[type] ?? 0) + 1;
  }
  return counts;
}

/// @username mentions in post/comment text (lowercase, deduped).
List<String> extractMentions(String text) {
  final seen = <String>{};
  final out = <String>[];
  for (final match in RegExp(
    r'@([a-zA-Z0-9][a-zA-Z0-9-]{2,29})',
  ).allMatches(text)) {
    final name = match.group(1)!.toLowerCase();
    if (seen.add(name)) out.add(name);
  }
  return out;
}

/// Notification filter tabs. Classification uses the real type /
/// route written when the notification was created — never guessed
/// from the title alone when a type exists.
enum NotificationFilter { all, opportunities, myPosts, mentions }

NotificationFilter classifyNotification({
  String? type,
  String? route,
  String title = '',
}) {
  final t = (type ?? '').toLowerCase();
  final r = (route ?? '').toLowerCase();
  if (t == 'mention' || title.toLowerCase().contains('mentioned you')) {
    return NotificationFilter.mentions;
  }
  if (t.contains('opportunit') ||
      r.contains('opportunit') ||
      r.contains('my_applications') ||
      r.contains('applications_received')) {
    return NotificationFilter.opportunities;
  }
  if (t.contains('post') ||
      t == 'follower_update' ||
      r.contains('explore_feed') ||
      r.contains('post_details') ||
      r.contains('student_home')) {
    return NotificationFilter.myPosts;
  }
  return NotificationFilter.all;
}

bool notificationMatchesFilter(
  NotificationFilter filter, {
  String? type,
  String? route,
  String title = '',
}) =>
    filter == NotificationFilter.all ||
    classifyNotification(type: type, route: route, title: title) == filter;

/// Catch-up kinds (Network tab). Only real, opted-in data:
/// birthdays need showBirthday, job changes need a stamped
/// affiliation change, anniversaries use the account date.
enum CatchUpKind { jobChange, birthday, anniversary }

/// True when [month]/[day] is today (birthday, opt-in only).
bool isBirthdayToday({
  required int? month,
  required int? day,
  required bool showBirthday,
  DateTime? now,
}) {
  if (!showBirthday || month == null || day == null) return false;
  final today = now ?? DateTime.now();
  return month == today.month && day == today.day;
}

/// Whole years since [createdAt] when today is the anniversary
/// (same month/day, at least one year), else 0.
int anniversaryYears(DateTime? createdAt, {DateTime? now}) {
  if (createdAt == null) return 0;
  final today = now ?? DateTime.now();
  if (createdAt.month != today.month || createdAt.day != today.day) {
    return 0;
  }
  final years = today.year - createdAt.year;
  return years > 0 ? years : 0;
}

/// A stamped affiliation change counts as a job change for 30 days.
bool isRecentJobChange(DateTime? changedAt, {DateTime? now}) {
  if (changedAt == null) return false;
  final age = (now ?? DateTime.now()).difference(changedAt);
  return !age.isNegative && age.inDays <= 30;
}

/// Poll results: votes per option index + total, from the real
/// pollVotes map {uid: optionIndex}.
({List<int> counts, int total}) pollResults(
  List<String> options,
  Map<String, int> votes,
) {
  final counts = List<int>.filled(options.length, 0);
  var total = 0;
  for (final index in votes.values) {
    if (index >= 0 && index < options.length) {
      counts[index]++;
      total++;
    }
  }
  return (counts: counts, total: total);
}

/// Connection state between me and another member.
enum ConnectionState { none, pendingSent, pendingReceived, connected }

String connectionButtonLabel(ConnectionState state) => switch (state) {
  ConnectionState.none => 'Connect',
  ConnectionState.pendingSent => 'Pending',
  ConnectionState.pendingReceived => 'Accept',
  ConnectionState.connected => 'Connected',
};

/// Deterministic connections/{pairId} document id (sorted uids),
/// mirrored in firestore.rules for audience checks.
String connectionPairId(String a, String b) =>
    a.compareTo(b) <= 0 ? '${a}_$b' : '${b}_$a';

/// Opportunity preferences match: type + city the user picked.
/// Empty preference lists match everything (no preference set).
bool opportunityMatchesPrefs({
  required String type,
  required String city,
  required List<String> preferredTypes,
  required String preferredCity,
}) {
  if (preferredTypes.isNotEmpty && !preferredTypes.contains(type)) {
    return false;
  }
  if (preferredCity.trim().isNotEmpty &&
      city.trim().toLowerCase() != preferredCity.trim().toLowerCase()) {
    return false;
  }
  return true;
}

/// Recent-search list maintenance: newest first, deduped, capped.
List<String> pushRecentSearch(List<String> recent, String query) {
  final value = query.trim();
  if (value.isEmpty) return recent;
  return [
    value,
    for (final item in recent)
      if (item.toLowerCase() != value.toLowerCase()) item,
  ].take(8).toList();
}

/// Presence label from a real lastActiveAt stamp. '' when unknown —
/// never invent "active now".
String presenceLabel(DateTime? lastActiveAt, {DateTime? now}) {
  if (lastActiveAt == null) return '';
  final age = (now ?? DateTime.now()).difference(lastActiveAt);
  if (age.isNegative || age.inMinutes < 5) return 'Active now';
  if (age.inMinutes < 60) return 'Active ${age.inMinutes}m ago';
  if (age.inHours < 24) return 'Active ${age.inHours}h ago';
  if (age.inDays < 7) return 'Active ${age.inDays}d ago';
  return '';
}
