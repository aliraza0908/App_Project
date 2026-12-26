/// True when every word of [query] appears somewhere in [haystack],
/// in any order and regardless of case — so "ui flutter ali" finds a
/// Flutter UI gig by Ali even though the words sit in different
/// fields. An empty or whitespace-only query matches everything.
bool matchesAllWords(String haystack, String query) {
  final words = query
      .trim()
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty);
  final text = haystack.toLowerCase();
  return words.every(text.contains);
}
