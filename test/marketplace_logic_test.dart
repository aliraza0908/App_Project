import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/marketplace/domain/marketplace_logic.dart';

MarketplaceGig gig({
  String id = 'g1',
  String title = 'I will build your Flutter app',
  String category = 'Development',
  String subcategory = 'Mobile Apps',
  int price = 5000,
  DateTime? createdAt,
  bool isActive = true,
}) => MarketplaceGig.fromMap(id, {
  'ownerId': 'seller1',
  'ownerName': 'Seller One',
  'title': title,
  'category': category,
  'subcategory': subcategory,
  'price': price,
  'deliveryDays': 3,
  'description': 'A real gig description for tests.',
  'isActive': isActive,
  'createdAt': createdAt,
});

OrderReview review({
  int rating = 5,
  int communication = 0,
  int service = 0,
  int recommend = 0,
}) => OrderReview(
  id: 'r$rating-$communication',
  reviewerId: 'buyer',
  revieweeId: 'seller1',
  rating: rating,
  communication: communication,
  serviceAsDescribed: service,
  recommend: recommend,
  text: 'Great work',
);

MarketplaceOrder order({
  String status = OrderStatus.completed,
  String paymentStatus = OrderPaymentStatus.funded,
  int total = 5000,
  String sellerId = 'seller1',
}) => MarketplaceOrder(
  id: 'o1',
  gigId: 'g1',
  gigTitle: 'Gig',
  buyerId: 'buyer1',
  buyerName: 'Buyer',
  sellerId: sellerId,
  sellerName: 'Seller',
  packageName: 'Basic',
  packagePrice: total,
  total: total,
  deliveryDays: 3,
  revisionsAllowed: 1,
  status: status,
  paymentStatus: paymentStatus,
);

void main() {
  group('legacy gig migration: default packages from price', () {
    test('gig without packages field derives Basic/Standard/Premium', () {
      final g = gig(price: 5000);
      expect(g.packages.map((p) => p.name), ['Basic', 'Standard', 'Premium']);
      expect(g.packages[0].price, 5000);
      expect(g.packages[1].price, greaterThan(5000));
      expect(g.packages[2].price, greaterThan(g.packages[1].price));
      expect(g.fromPriceValue, 5000);
      expect(validatePackages(g.packages), isNull);
    });

    test('stored valid packages win over defaults', () {
      final g = MarketplaceGig.fromMap('g2', {
        'ownerId': 's',
        'title': 'Stored packages gig',
        'category': 'Design',
        'price': 3000,
        'deliveryDays': 2,
        'description': 'desc',
        'packages': [
          {
            'name': 'Basic',
            'price': 3000,
            'deliveryDays': 2,
            'features': ['Logo'],
            'revisions': 1,
          },
          {
            'name': 'Standard',
            'price': 6000,
            'deliveryDays': 3,
            'features': ['Logo', 'Brand kit'],
            'revisions': 2,
          },
          {
            'name': 'Premium',
            'price': 12000,
            'deliveryDays': 5,
            'features': ['All'],
            'revisions': 3,
          },
        ],
      });
      expect(g.packages[1].price, 6000);
      expect(g.fromPriceValue, 3000);
    });

    test('invalid stored packages fall back to derived defaults', () {
      final packages = packagesForGig(
        storedPackages: [
          {'name': 'Basic', 'price': 100, 'deliveryDays': 1, 'features': []},
        ],
        price: 4000,
        deliveryDays: 4,
      );
      expect(packages.length, 3);
      expect(packages[0].price, 4000);
    });

    test('post-shaped legacy doc maps author/text/media fields', () {
      final g = MarketplaceGig.fromMap('p1', {
        'authorId': 'u9',
        'authorName': 'Old Poster',
        'title': 'Old gig post',
        'text': 'Posted before the marketplace existed.',
        'price': 2500,
        'mediaUrl': 'https://example.com/cover.png',
      });
      expect(g.sellerId, 'u9');
      expect(g.sellerName, 'Old Poster');
      expect(g.description, contains('before the marketplace'));
      expect(g.galleryUrls, ['https://example.com/cover.png']);
      expect(g.packages.length, 3);
    });

    test('extras/faqs/requirements parse and drop junk', () {
      final g = MarketplaceGig.fromMap('g3', {
        'ownerId': 's',
        'title': 'Full gig',
        'category': 'Writing',
        'price': 2000,
        'deliveryDays': 2,
        'description': 'desc',
        'extras': [
          {'id': 'e1', 'title': 'Fast delivery', 'price': 1000, 'extraDays': 0},
          {'id': 'e2', 'title': '', 'price': 500},
          {'id': 'e3', 'title': 'Free extra', 'price': 0},
        ],
        'faqs': [
          {'question': 'Q?', 'answer': 'A.'},
          {'question': '', 'answer': 'orphan'},
        ],
        'requirements': [
          {'question': 'Your topic?', 'required': true, 'type': 'text'},
          {
            'question': 'Tone?',
            'required': false,
            'type': 'choice',
            'options': ['Formal', 'Casual'],
          },
        ],
      });
      expect(g.extras.length, 1);
      expect(g.faqs.length, 1);
      expect(g.requirements.length, 2);
      expect(g.requirements[1].options, ['Formal', 'Casual']);
    });
  });

  group('categories and tags', () {
    test('five categories match firestore.rules, subcategories exist', () {
      expect(marketplaceCategories, [
        'Development',
        'Design',
        'AI & Data',
        'Writing',
        'Marketing',
      ]);
      for (final c in marketplaceCategories) {
        expect(subcategoriesFor(c), isNotEmpty);
      }
      expect(isMarketplaceCategory('Cooking'), isFalse);
    });

    test('tags normalize, dedupe and cap', () {
      expect(normalizeTags([' Flutter ', 'flutter', '', 'UI']), [
        'flutter',
        'ui',
      ]);
      expect(normalizeTags(List.generate(15, (i) => 'tag$i')).length, 10);
    });
  });

  group('order status transitions', () {
    test('happy path actors', () {
      expect(
        canTransitionOrder(
          OrderStatus.pendingPayment,
          OrderStatus.pendingVerification,
          OrderActor.buyer,
        ),
        isTrue,
      );
      expect(
        canTransitionOrder(
          OrderStatus.pendingVerification,
          OrderStatus.inProgress,
          OrderActor.admin,
        ),
        isTrue,
      );
      expect(
        canTransitionOrder(
          OrderStatus.inProgress,
          OrderStatus.delivered,
          OrderActor.seller,
        ),
        isTrue,
      );
      expect(
        canTransitionOrder(
          OrderStatus.delivered,
          OrderStatus.completed,
          OrderActor.buyer,
        ),
        isTrue,
      );
      expect(
        canTransitionOrder(
          OrderStatus.delivered,
          OrderStatus.revisionRequested,
          OrderActor.buyer,
        ),
        isTrue,
      );
      expect(
        canTransitionOrder(
          OrderStatus.revisionRequested,
          OrderStatus.delivered,
          OrderActor.seller,
        ),
        isTrue,
      );
    });

    test('wrong actors and skipped steps are rejected', () {
      // Seller cannot verify their own payment.
      expect(
        canTransitionOrder(
          OrderStatus.pendingVerification,
          OrderStatus.inProgress,
          OrderActor.seller,
        ),
        isFalse,
      );
      // Buyer cannot deliver; seller cannot accept own delivery.
      expect(
        canTransitionOrder(
          OrderStatus.inProgress,
          OrderStatus.delivered,
          OrderActor.buyer,
        ),
        isFalse,
      );
      expect(
        canTransitionOrder(
          OrderStatus.delivered,
          OrderStatus.completed,
          OrderActor.seller,
        ),
        isFalse,
      );
      // No skipping escrow: pending_payment cannot jump to delivered.
      expect(
        canTransitionOrder(
          OrderStatus.pendingPayment,
          OrderStatus.delivered,
          OrderActor.seller,
        ),
        isFalse,
      );
      // Terminal states never move.
      for (final to in OrderStatus.all) {
        expect(
          canTransitionOrder(OrderStatus.completed, to, OrderActor.admin),
          isFalse,
        );
        expect(
          canTransitionOrder(OrderStatus.refunded, to, OrderActor.admin),
          isFalse,
        );
      }
    });

    test('dispute resolution is admin-only', () {
      expect(
        canTransitionOrder(
          OrderStatus.delivered,
          OrderStatus.disputed,
          OrderActor.buyer,
        ),
        isTrue,
      );
      expect(
        canTransitionOrder(
          OrderStatus.disputed,
          OrderStatus.refunded,
          OrderActor.buyer,
        ),
        isFalse,
      );
      expect(
        canTransitionOrder(
          OrderStatus.disputed,
          OrderStatus.refunded,
          OrderActor.admin,
        ),
        isTrue,
      );
      expect(
        canTransitionOrder(
          OrderStatus.disputed,
          OrderStatus.completed,
          OrderActor.admin,
        ),
        isTrue,
      );
    });

    test('revision only while revisions remain', () {
      expect(
        canRequestRevision(
          status: OrderStatus.delivered,
          revisionsUsed: 0,
          revisionsAllowed: 1,
        ),
        isTrue,
      );
      expect(
        canRequestRevision(
          status: OrderStatus.delivered,
          revisionsUsed: 1,
          revisionsAllowed: 1,
        ),
        isFalse,
      );
      expect(
        canRequestRevision(
          status: OrderStatus.inProgress,
          revisionsUsed: 0,
          revisionsAllowed: 2,
        ),
        isFalse,
      );
    });

    test('nobody can order their own gig', () {
      expect(
        validateNewOrder(buyerId: 'me', sellerId: 'me', total: 5000),
        isNotNull,
      );
      expect(
        validateNewOrder(buyerId: 'me', sellerId: 'you', total: 5000),
        isNull,
      );
    });
  });

  group('auto-complete eligibility', () {
    final deliveredAt = DateTime(2026, 12, 20, 10);
    test('eligible after 3 silent days with funded escrow', () {
      expect(
        isAutoCompleteEligible(
          status: OrderStatus.delivered,
          paymentStatus: OrderPaymentStatus.funded,
          deliveredAt: deliveredAt,
          now: deliveredAt.add(const Duration(days: 3)),
        ),
        isTrue,
      );
      expect(
        isAutoCompleteEligible(
          status: OrderStatus.delivered,
          paymentStatus: OrderPaymentStatus.funded,
          deliveredAt: deliveredAt,
          now: deliveredAt.add(const Duration(days: 2, hours: 23)),
        ),
        isFalse,
      );
    });

    test('not eligible unfunded, undelivered or disputed', () {
      final later = deliveredAt.add(const Duration(days: 10));
      expect(
        isAutoCompleteEligible(
          status: OrderStatus.delivered,
          paymentStatus: OrderPaymentStatus.pending,
          deliveredAt: deliveredAt,
          now: later,
        ),
        isFalse,
      );
      expect(
        isAutoCompleteEligible(
          status: OrderStatus.disputed,
          paymentStatus: OrderPaymentStatus.funded,
          deliveredAt: deliveredAt,
          now: later,
        ),
        isFalse,
      );
      expect(
        isAutoCompleteEligible(
          status: OrderStatus.delivered,
          paymentStatus: OrderPaymentStatus.funded,
          deliveredAt: null,
          now: later,
        ),
        isFalse,
      );
    });
  });

  group('countdown', () {
    final now = DateTime(2026, 12, 25, 12);
    test('formats days/hours, hours/minutes and overdue', () {
      expect(
        formatCountdown(
          dueAt: now.add(const Duration(days: 2, hours: 3)),
          now: now,
        ),
        '2d 3h left',
      );
      expect(
        formatCountdown(
          dueAt: now.add(const Duration(hours: 5, minutes: 12)),
          now: now,
        ),
        '5h 12m left',
      );
      expect(
        formatCountdown(
          dueAt: now.subtract(const Duration(days: 1, hours: 2)),
          now: now,
        ),
        '1d 2h overdue',
      );
      expect(formatCountdown(dueAt: null, now: now), 'No deadline yet');
    });

    test('late flag and progress clamp', () {
      expect(
        isLate(dueAt: now.subtract(const Duration(minutes: 1)), now: now),
        isTrue,
      );
      expect(
        isLate(dueAt: now.add(const Duration(minutes: 1)), now: now),
        isFalse,
      );
      expect(
        deliveryProgress(
          startedAt: now,
          dueAt: now.add(const Duration(days: 4)),
          now: now.add(const Duration(days: 1)),
        ),
        closeTo(0.25, 0.001),
      );
      expect(
        deliveryProgress(
          startedAt: now,
          dueAt: now.add(const Duration(days: 4)),
          now: now.add(const Duration(days: 9)),
        ),
        1,
      );
      expect(deliveryProgress(startedAt: null, dueAt: null, now: now), 0);
    });
  });

  group('rating aggregate from real reviews only', () {
    test('empty means no reviews, never a fake score', () {
      final agg = aggregateReviews(const []);
      expect(agg.hasReviews, isFalse);
      expect(agg.count, 0);
      expect(agg.average, 0);
    });

    test('average, subscores and distribution', () {
      final agg = aggregateReviews([
        review(rating: 5, communication: 5, service: 4, recommend: 5),
        review(rating: 4, communication: 3, service: 4, recommend: 4),
        review(rating: 5), // legacy review without subscores
      ]);
      expect(agg.count, 3);
      expect(agg.average, closeTo(14 / 3, 0.001));
      // Subscores average only over reviews that have them.
      expect(agg.communicationAverage, 4);
      expect(agg.serviceAverage, 4);
      expect(agg.recommendAverage, 4.5);
      expect(agg.distribution[5], 2);
      expect(agg.distribution[4], 1);
      expect(agg.distribution[1], 0);
    });

    test('invalid ratings are ignored', () {
      final agg = aggregateReviews([review(rating: 0), review(rating: 9)]);
      expect(agg.hasReviews, isFalse);
    });

    test('review validation requires all subscores', () {
      expect(
        validateOrderReview(
          rating: 5,
          communication: 0,
          serviceAsDescribed: 5,
          recommend: 5,
          text: 'Great',
        ),
        isNotNull,
      );
      expect(
        validateOrderReview(
          rating: 5,
          communication: 5,
          serviceAsDescribed: 5,
          recommend: 5,
          text: 'Great work, fast delivery',
        ),
        isNull,
      );
    });
  });

  group('seller earnings from real orders', () {
    test('completed and released count once; escrow kept apart', () {
      final earnings = sellerEarnings([
        order(total: 5000), // completed + funded
        order(
          total: 7000,
          paymentStatus: OrderPaymentStatus.released,
        ), // completed+released
        order(total: 3000, status: OrderStatus.inProgress), // funded, active
        order(
          total: 2000,
          status: OrderStatus.pendingPayment,
          paymentStatus: OrderPaymentStatus.pending,
        ),
        order(
          total: 9000,
          status: OrderStatus.cancelled,
          paymentStatus: OrderPaymentStatus.refunded,
        ),
        order(total: 4000, sellerId: 'someone-else'),
      ], 'seller1');
      expect(earnings.earned, 12000);
      expect(earnings.inEscrow, 3000);
      expect(earnings.awaitingPayment, 2000);
      expect(earnings.completedOrders, 2);
      expect(earnings.activeOrders, 1);
      expect(earnings.cancelledOrders, 1);
    });

    test('no orders means zero earnings', () {
      final earnings = sellerEarnings(const [], 'seller1');
      expect(earnings.earned, 0);
      expect(earnings.completedOrders, 0);
    });
  });

  group('browse filter and sort', () {
    final gigs = [
      gig(
        id: 'a',
        title: 'Flutter app UI',
        price: 8000,
        createdAt: DateTime(2026, 12, 20),
      ),
      gig(
        id: 'b',
        title: 'Logo design',
        category: 'Design',
        subcategory: 'Logo & Branding',
        price: 3000,
        createdAt: DateTime(2026, 12, 24),
      ),
      gig(
        id: 'c',
        title: 'Flutter backend API',
        price: 5000,
        createdAt: DateTime(2026, 12, 22),
      ),
      gig(id: 'd', title: 'Paused gig', price: 1000, isActive: false),
    ];

    test('category, subcategory and query filters; paused hidden', () {
      expect(
        filterMarketplaceGigs(gigs, category: 'Development').map((g) => g.id),
        containsAll(['a', 'c']),
      );
      expect(filterMarketplaceGigs(gigs, category: 'Development').length, 2);
      expect(
        filterMarketplaceGigs(gigs, query: 'flutter backend').map((g) => g.id),
        ['c'],
      );
      expect(
        filterMarketplaceGigs(gigs).map((g) => g.id),
        isNot(contains('d')),
      );
    });

    test('price and newest sorts', () {
      expect(
        filterMarketplaceGigs(
          gigs,
          sort: MarketplaceSort.priceLow,
        ).map((g) => g.id),
        ['b', 'c', 'a'],
      );
      expect(
        filterMarketplaceGigs(
          gigs,
          sort: MarketplaceSort.newest,
        ).map((g) => g.id),
        ['b', 'c', 'a'],
      );
    });

    test('best rated puts reviewed gigs above unreviewed', () {
      final aggregates = {
        'a': aggregateReviews([review(rating: 5)]),
        'c': aggregateReviews([review(rating: 3), review(rating: 3)]),
        // b has no reviews at all.
      };
      expect(
        filterMarketplaceGigs(
          gigs,
          sort: MarketplaceSort.bestRated,
          aggregates: aggregates,
        ).map((g) => g.id),
        ['a', 'c', 'b'],
      );
      expect(
        filterMarketplaceGigs(
          gigs,
          sort: MarketplaceSort.mostReviewed,
          aggregates: aggregates,
        ).map((g) => g.id),
        ['c', 'a', 'b'],
      );
    });
  });

  group('checkout math and requirements', () {
    const package = GigPackage(
      name: 'Standard',
      price: 9000,
      deliveryDays: 5,
      features: ['All'],
      revisions: 2,
    );
    const extras = [
      GigExtra(id: 'e1', title: 'Fast delivery', price: 2000, extraDays: 0),
      GigExtra(id: 'e2', title: 'Extra screen', price: 1500, extraDays: 1),
    ];
    test('total and delivery include extras', () {
      expect(orderTotal(package, extras), 12500);
      expect(orderDeliveryDays(package, extras), 6);
      expect(formatPkr(12500), 'PKR 12,500');
      expect(formatPkr(1000000), 'PKR 1,000,000');
    });

    test('required answers and choice options enforced', () {
      const requirements = [
        GigRequirement(question: 'Your logo?'),
        GigRequirement(
          question: 'Tone?',
          required: false,
          type: 'choice',
          options: ['Formal', 'Casual'],
        ),
      ];
      expect(validateRequirementAnswers(requirements, const {}), isNotNull);
      expect(
        validateRequirementAnswers(requirements, {
          'Your logo?': 'Attached',
          'Tone?': 'Wild',
        }),
        isNotNull,
      );
      expect(
        validateRequirementAnswers(requirements, {
          'Your logo?': 'Attached',
          'Tone?': 'Formal',
        }),
        isNull,
      );
    });
  });

  group('briefs and offers', () {
    test('brief validation', () {
      expect(
        validateBrief(
          title: 'Short',
          description: 'x' * 40,
          category: 'Design',
          budgetMin: 1000,
          budgetMax: 5000,
          deliveryDays: 7,
        ),
        isNotNull,
      );
      expect(
        validateBrief(
          title: 'I need a logo for my bakery',
          description: 'x' * 40,
          category: 'Design',
          budgetMin: 1000,
          budgetMax: 5000,
          deliveryDays: 7,
        ),
        isNull,
      );
      expect(
        validateBrief(
          title: 'I need a logo for my bakery',
          description: 'x' * 40,
          category: 'Design',
          budgetMin: 6000,
          budgetMax: 5000,
          deliveryDays: 7,
        ),
        isNotNull,
      );
    });

    test('offer validation and transitions', () {
      expect(
        validateOffer(
          message: 'x' * 30,
          price: 4000,
          deliveryDays: 5,
          revisions: 1,
          sellerId: 'me',
          briefBuyerId: 'me',
        ),
        isNotNull,
      );
      expect(
        canTransitionOffer(
          OfferStatus.pending,
          OfferStatus.accepted,
          actorIsBuyer: true,
          actorIsSeller: false,
        ),
        isTrue,
      );
      expect(
        canTransitionOffer(
          OfferStatus.pending,
          OfferStatus.accepted,
          actorIsBuyer: false,
          actorIsSeller: true,
        ),
        isFalse,
      );
      expect(
        canTransitionOffer(
          OfferStatus.pending,
          OfferStatus.withdrawn,
          actorIsBuyer: false,
          actorIsSeller: true,
        ),
        isTrue,
      );
      expect(
        canTransitionOffer(
          OfferStatus.accepted,
          OfferStatus.withdrawn,
          actorIsBuyer: false,
          actorIsSeller: true,
        ),
        isFalse,
      );
    });
  });

  group('create-gig draft validation', () {
    test('valid draft passes, broken pieces fail', () {
      final packages = defaultPackages(5000, 3);
      String? run({
        String title = 'I will design your brand identity',
        String description =
            'A complete brand identity package with logo, colors, '
            'typography and a usage guide, delivered with source files '
            'and full ownership transfer to you.',
        List<GigExtra> extras = const [],
        List<GigRequirement> requirements = const [],
      }) => validateGigDraft(
        title: title,
        category: 'Design',
        subcategory: 'Logo & Branding',
        tags: const ['logo'],
        description: description,
        packages: packages,
        extras: extras,
        faqs: const [],
        requirements: requirements,
      );
      expect(run(), isNull);
      expect(run(title: 'Logo'), isNotNull);
      expect(run(description: 'Too short'), isNotNull);
      expect(
        run(
          extras: const [GigExtra(id: 'e', title: 'Extra', price: 50)],
        ),
        isNotNull,
      );
      expect(
        run(
          requirements: const [
            GigRequirement(
              question: 'Tone?',
              type: 'choice',
              options: ['Only one'],
            ),
          ],
        ),
        isNotNull,
      );
    });
  });

  group('pakistani mobile normalization', () {
    test('accepts local and international forms', () {
      expect(normalizePkMobileNumber('0333-6868936'), '03336868936');
      expect(normalizePkMobileNumber('+92 333 6868936'), '03336868936');
      expect(normalizePkMobileNumber('923336868936'), '03336868936');
      expect(normalizePkMobileNumber('12345'), isNull);
    });
  });
}
