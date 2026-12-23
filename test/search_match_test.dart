import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/shared/search_match.dart';

void main() {
  group('matchesAllWords', () {
    const haystack = 'Ali Raza Flutter UI developer';

    test('every word must appear, in any order, across fields', () {
      expect(matchesAllWords(haystack, 'ui flutter ali'), isTrue);
      expect(matchesAllWords(haystack, '  FLUTTER   raza '), isTrue);
      expect(matchesAllWords(haystack, 'flutter python'), isFalse);
    });

    test('empty or whitespace-only query matches everything', () {
      expect(matchesAllWords(haystack, ''), isTrue);
      expect(matchesAllWords(haystack, '   '), isTrue);
    });
  });
}
