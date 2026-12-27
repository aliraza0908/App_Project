import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/data/store.dart';
import 'package:talaash_app/features/gigs/domain/gig_filter.dart';
import 'package:talaash_app/features/payments/domain/payment_gateway.dart';
import 'package:talaash_app/features/reviews/domain/review.dart';

void main() {
  group('gig search/filter/sort', () {
    final gigs = [
      TGig(1, 'Flutter app UI', 'Development', 15000, 'Mobile screens', 'Ali'),
      TGig(2, 'Logo design', 'Design', 4000, 'Brand identity', 'Sara'),
      TGig(3, 'Chatbot with AI', 'AI & Data', 30000, 'RAG assistant', 'Ali'),
    ];
    test('search matches title and owner', () {
      expect(filterGigs(gigs, query: 'flutter').single.id, 1);
      expect(filterGigs(gigs, query: 'ali').length, 2);
    });
    test('multi-word search matches every word in any order', () {
      // Words spread across title, description and owner, reversed.
      expect(filterGigs(gigs, query: 'ali screens flutter').single.id, 1);
      expect(filterGigs(gigs, query: '  flutter   ui ').single.id, 1);
      // One unmatched word excludes the gig.
      expect(filterGigs(gigs, query: 'flutter python'), isEmpty);
      expect(filterGigs(gigs, query: '   ').length, 3);
    });
    test('category and budget filters combine', () {
      expect(filterGigs(gigs, category: 'Design').single.id, 2);
      expect(filterGigs(gigs, maxPrice: 20000).map((g) => g.id), [1, 2]);
    });
    test('price sorting', () {
      expect(filterGigs(gigs, sort: GigSort.priceLow).first.id, 2);
      expect(filterGigs(gigs, sort: GigSort.priceHigh).first.id, 3);
    });
  });

  group('ratings', () {
    test('summary averages only received reviews', () {
      final reviews = [
        const Review(
          id: 'a',
          applicationId: '1',
          reviewerId: 'x',
          revieweeId: 'me',
          rating: 5,
          text: '',
        ),
        const Review(
          id: 'b',
          applicationId: '2',
          reviewerId: 'y',
          revieweeId: 'me',
          rating: 3,
          text: '',
        ),
        const Review(
          id: 'c',
          applicationId: '3',
          reviewerId: 'me',
          revieweeId: 'x',
          rating: 1,
          text: '',
        ),
      ];
      final summary = ratingSummary(reviews, 'me');
      expect(summary.count, 2);
      expect(summary.average, 4);
      expect(ratingSummary(reviews, 'nobody').count, 0);
    });
  });

  group('escrow transitions', () {
    test('only pending->funded->released/refunded', () {
      expect(canTransitionPayment('pending', 'funded'), isTrue);
      expect(canTransitionPayment('funded', 'released'), isTrue);
      expect(canTransitionPayment('funded', 'refunded'), isTrue);
      expect(canTransitionPayment('pending', 'released'), isFalse);
      expect(canTransitionPayment('released', 'refunded'), isFalse);
    });
  });

  group('profile completeness', () {
    test('scores filled fields', () {
      final store = TalaashStore();
      expect(store.profileCompleteness, 0);
      store.name = 'Ali';
      store.skills = 'Flutter';
      expect(store.profileCompleteness, 25);
      store.photoUrl = 'https://example.com/p.jpg';
      store.about = 'Student developer building apps';
      store.portfolio.add('Talaash');
      expect(store.profileCompleteness, 70);
      store.education = [const ProfileEntry(title: 'BS CS')];
      store.certificates = [const ProfileEntry(title: 'Flutter cert')];
      store.achievements = [const ProfileEntry(title: 'Hackathon win')];
      expect(store.profileCompleteness, 100);
      expect(store.profileMissingSteps, isEmpty);
    });
    test('theme mode mapping', () {
      final store = TalaashStore();
      expect(store.themeMode.name, 'system');
      store.setThemeMode('dark');
      expect(store.themeMode.name, 'dark');
    });
  });
}
