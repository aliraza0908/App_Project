import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/core/validators.dart';
import 'package:talaash_app/features/gigs/data/models/gig_model.dart';
import 'package:talaash_app/features/gigs/domain/entities/gig.dart';

void main() {
  group('Gig model', () {
    test('toMap / fromMap round trip keeps every field', () {
      const gig = GigModel(
        id: 'abc',
        title: 'Flutter UI from Figma',
        category: 'Development',
        price: 12000,
        deliveryDays: 7,
        description: 'Pixel-perfect Flutter screens from your Figma file.',
        contactEmail: 'ali@example.com',
        isActive: false,
      );
      final map = gig.toMap();
      expect(map['titleLower'], 'flutter ui from figma');
      final back = GigModel.fromMap('abc', map);
      expect(back.hasSameContent(gig), true);
      expect(back.id, 'abc');
    });

    test('unknown category falls back safely', () {
      final gig = GigModel.fromMap('x', {
        'title': 'Something',
        'category': 'Cooking',
      });
      expect(gig.category, gigCategories.first);
    });
  });

  group('Gig validation', () {
    test('required and length rules', () {
      expect(GigValidators.title(''), isNotNull);
      expect(GigValidators.title('abc'), isNotNull);
      expect(GigValidators.title('A' * 121), isNotNull); // web limit 120
      expect(GigValidators.title('Logo design'), isNull);
      expect(GigValidators.description('too short'), isNotNull);
      expect(GigValidators.category(null), isNotNull);
    });

    test('numeric ranges', () {
      expect(GigValidators.price('abc'), isNotNull);
      expect(GigValidators.price('100'), isNotNull);
      expect(
        GigValidators.price('10000001'),
        isNotNull,
      ); // web limit 10,000,000
      expect(GigValidators.price('5000'), isNull);
      expect(GigValidators.deliveryDays('0'), isNotNull);
      expect(GigValidators.deliveryDays('61'), isNotNull);
      expect(GigValidators.deliveryDays('5'), isNull);
    });

    test('email format', () {
      expect(GigValidators.email('ali@'), isNotNull);
      expect(GigValidators.email('ali.example.com'), isNotNull);
      expect(GigValidators.email('ali@example.com'), isNull);
    });
  });
}
