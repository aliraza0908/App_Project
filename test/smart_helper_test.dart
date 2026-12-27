import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/ai/smart_helper.dart';

void main() {
  group('SmartHelper (on-device, rule-based)', () {
    test('search suggestions expand synonyms', () {
      expect(SmartHelper.searchSuggestions('logo'), contains('branding'));
      expect(SmartHelper.searchSuggestions(''), isNotEmpty);
    });

    test('gig description is professional and editable', () {
      final text = SmartHelper.gigDescription(
        title: 'Logo design',
        category: 'Design',
        skills: 'Figma, branding',
      );
      expect(text, contains('Logo design'));
      expect(text, contains('What you get:'));
      expect(text.length, greaterThan(120));
    });

    test('match score explains itself', () {
      final result = SmartHelper.matchScore(
        gigText: 'Flutter app with Firebase',
        skills: 'flutter, firebase, python',
      );
      expect(result.score, greaterThan(50));
      expect(result.matched, containsAll(['flutter', 'firebase']));
      expect(SmartHelper.matchScore(gigText: 'x', skills: '').score, 0);
    });
  });
}
