import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/product/domain/product_logic.dart';

void main() {
  group('seller levels are earned', () {
    test('new seller by default', () {
      expect(
        sellerLevel(completedOrders: 0, ratingAverage: 0, ratingCount: 0),
        SellerLevel.newSeller,
      );
      expect(
        sellerLevel(completedOrders: 2, ratingAverage: 5, ratingCount: 2),
        SellerLevel.newSeller,
      );
    });
    test('rising needs 3+ orders and 4.5+', () {
      expect(
        sellerLevel(completedOrders: 3, ratingAverage: 4.5, ratingCount: 3),
        SellerLevel.rising,
      );
      expect(
        sellerLevel(completedOrders: 9, ratingAverage: 4.4, ratingCount: 9),
        SellerLevel.newSeller,
      );
    });
    test('pro needs 10+ orders, 5+ reviews, 4.7+', () {
      expect(
        sellerLevel(completedOrders: 10, ratingAverage: 4.7, ratingCount: 5),
        SellerLevel.pro,
      );
      expect(
        sellerLevel(completedOrders: 20, ratingAverage: 4.9, ratingCount: 4),
        SellerLevel.rising,
      );
    });
    test('completed orders counted for the seller only', () {
      final apps = [
        (applicantId: 'me', status: 'Completed'),
        (applicantId: 'me', status: 'Accepted'),
        (applicantId: 'other', status: 'Completed'),
        (applicantId: null, status: 'Completed'),
      ];
      expect(completedOrdersFor(apps, 'me'), 1);
    });
  });

  group('gig packages', () {
    test('defaults are three increasing tiers', () {
      final pkgs = defaultPackages(5000, 3);
      expect(pkgs.map((p) => p.name), ['Basic', 'Standard', 'Premium']);
      expect(validatePackages(pkgs), isNull);
      expect(pkgs[1].price, greaterThan(pkgs[0].price));
      expect(pkgs[2].price, greaterThan(pkgs[1].price));
    });
    test('validation rejects flat prices and missing features', () {
      final flat = [
        const GigPackage(
          name: 'Basic',
          price: 5000,
          deliveryDays: 3,
          features: ['A'],
        ),
        const GigPackage(
          name: 'Standard',
          price: 5000,
          deliveryDays: 4,
          features: ['B'],
        ),
        const GigPackage(
          name: 'Premium',
          price: 9000,
          deliveryDays: 5,
          features: ['C'],
        ),
      ];
      expect(validatePackages(flat), isNotNull);
      final noFeatures = [
        const GigPackage(
          name: 'Basic',
          price: 1000,
          deliveryDays: 3,
          features: [],
        ),
        const GigPackage(
          name: 'Standard',
          price: 2000,
          deliveryDays: 4,
          features: ['B'],
        ),
        const GigPackage(
          name: 'Premium',
          price: 3000,
          deliveryDays: 5,
          features: ['C'],
        ),
      ];
      expect(validatePackages(noFeatures), isNotNull);
    });
    test('stored packages round-trip, bad data falls back to defaults', () {
      final stored = defaultPackages(4000, 2).map((p) => p.toMap()).toList();
      final parsed = packagesFromStored(stored, 4000, 2);
      expect(parsed[2].price, defaultPackages(4000, 2)[2].price);
      expect(packagesFromStored('junk', 4000, 2).length, 3);
      expect(packagesFromStored(null, 4000, 2).first.price, 4000);
    });
  });

  group('teacher endorsements', () {
    test('cannot endorse yourself', () {
      expect(
        canRequestEndorsement(
          requesterId: 'me',
          endorserId: 'me',
          skill: 'Flutter',
        ),
        isFalse,
      );
      expect(
        canRequestEndorsement(
          requesterId: 'me',
          endorserId: 'teacher',
          skill: 'Flutter',
        ),
        isTrue,
      );
      expect(
        canRequestEndorsement(
          requesterId: 'me',
          endorserId: 'teacher',
          skill: 'x',
        ),
        isFalse,
      );
    });
    test('only endorser or admin decides, never the student', () {
      expect(
        canDecideEndorsement(
          actorId: 'teacher',
          studentId: 'me',
          endorserId: 'teacher',
          actorIsAdmin: false,
          status: 'pending',
        ),
        isTrue,
      );
      expect(
        canDecideEndorsement(
          actorId: 'me',
          studentId: 'me',
          endorserId: 'teacher',
          actorIsAdmin: true,
          status: 'pending',
        ),
        isFalse,
      );
      expect(
        canDecideEndorsement(
          actorId: 'admin',
          studentId: 'me',
          endorserId: 'teacher',
          actorIsAdmin: true,
          status: 'approved',
        ),
        isFalse,
      );
    });
  });

  group('premium manual flow', () {
    test('plans exist with fixed prices matching firestore.rules', () {
      expect(premiumPlanById('monthly')!.pricePkr, 999);
      expect(premiumPlanById('semester')!.pricePkr, 2499);
      expect(premiumPlanById('nope'), isNull);
    });
    test('user can never self-activate', () {
      expect(canTransitionPremium('pending_payment', 'active'), isFalse);
      expect(
        canTransitionPremium('pending_payment', 'pending_verification'),
        isTrue,
      );
      expect(canTransitionPremium('pending_verification', 'active'), isTrue);
      expect(
        canTransitionPremium('pending_verification', 'pending_payment'),
        isTrue,
      );
    });
    test('active only before expiry', () {
      final now = DateTime(2026, 12, 20);
      expect(isPremiumActive('active', DateTime(2027, 1, 1), now), isTrue);
      expect(isPremiumActive('active', DateTime(2026, 12, 1), now), isFalse);
      expect(
        isPremiumActive('pending_verification', DateTime(2027), now),
        isFalse,
      );
      expect(
        premiumExpiry(now, premiumPlans.first),
        now.add(const Duration(days: 30)),
      );
    });
  });

  group('milestones', () {
    test('proposed -> accepted -> completed only', () {
      expect(canTransitionMilestone('proposed', 'accepted'), isTrue);
      expect(canTransitionMilestone('proposed', 'declined'), isTrue);
      expect(canTransitionMilestone('proposed', 'completed'), isFalse);
      expect(canTransitionMilestone('accepted', 'completed'), isTrue);
      expect(canTransitionMilestone('completed', 'accepted'), isFalse);
    });
  });

  group('analytics and alerts', () {
    test('conversion never NaN', () {
      expect(
        const GigAnalytics(
          views: 0,
          applications: 0,
          saves: 0,
        ).conversionPercent,
        0,
      );
      expect(
        const GigAnalytics(
          views: 200,
          applications: 10,
          saves: 5,
        ).conversionPercent,
        5,
      );
    });
    test('skill matching for alerts', () {
      expect(
        matchesSkills(
          userSkills: 'Flutter, Dart, Firebase',
          title: 'Flutter app for a shop',
          description: 'Need a mobile app',
          category: 'Development',
        ),
        isTrue,
      );
      expect(
        matchesSkills(
          userSkills: 'Logo design',
          title: 'Accounting spreadsheet',
          description: 'Excel formulas',
          category: 'Writing',
        ),
        isFalse,
      );
      expect(
        matchesSkills(
          userSkills: '',
          title: 'Flutter app',
          description: '',
          category: 'Development',
        ),
        isFalse,
      );
    });
  });
}
