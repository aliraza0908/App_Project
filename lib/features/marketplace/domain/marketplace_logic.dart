/// Fiverr-style marketplace domain logic for Talaash: gig packages,
/// extras, FAQs, buyer requirements, order lifecycle, escrow payment
/// states, real-review rating aggregates, seller earnings, delivery
/// countdowns, buyer briefs and offers.
///
/// Pure Dart — no Flutter, no Firebase imports — so every rule here is
/// unit-tested (test/marketplace_logic_test.dart) and the same rules
/// are mirrored in firestore.rules where the server must enforce them.
///
/// Honesty rules baked in:
/// - Ratings/counts come ONLY from real review/order documents passed
///   in. Empty input means "No reviews yet", never an invented score.
/// - Legacy gigs without a stored `packages` field get Basic /
///   Standard / Premium tiers derived from their stored price and
///   delivery days (see [packagesForGig]); nothing is back-filled
///   with fake sales, views or ratings.
library;

import '../../gigs/domain/entities/gig.dart' show gigCategories;
import '../../product/domain/product_logic.dart';

export '../../product/domain/product_logic.dart'
    show GigPackage, defaultPackages, packagesFromStored, validatePackages;

// ---------------------------------------------------------------------
// Categories (top level matches firestore.rules validGig categories)
// ---------------------------------------------------------------------

/// The five sellable categories. Stored values must stay in sync with
/// `validGig` / `validPublicGig` in firestore.rules.
const List<String> marketplaceCategories = gigCategories;

const Map<String, List<String>> marketplaceSubcategories = {
  'Development': [
    'Web Development',
    'Mobile Apps',
    'AI Chatbots',
    'Automation',
    'APIs & Backend',
    'Bug Fixing',
  ],
  'Design': [
    'Logo & Branding',
    'UI/UX Design',
    'Social Media Design',
    'Illustration',
    'Presentation Design',
  ],
  'AI & Data': [
    'Machine Learning',
    'Chatbots',
    'Computer Vision',
    'Data Analysis',
    'Data Entry',
  ],
  'Writing': [
    'Content Writing',
    'Resume Writing',
    'Copywriting',
    'Academic Writing',
    'Proofreading',
  ],
  'Marketing': [
    'Social Media Marketing',
    'SEO',
    'Ads Management',
    'Email Marketing',
    'Video Marketing',
  ],
};

List<String> subcategoriesFor(String category) =>
    marketplaceSubcategories[category] ?? const [];

bool isMarketplaceCategory(String category) =>
    marketplaceCategories.contains(category);

/// Normalizes free-form tags: trimmed, lower-cased, de-duplicated,
/// max 10 tags of at most 30 characters.
List<String> normalizeTags(Iterable<String> raw) {
  final seen = <String>{};
  final out = <String>[];
  for (final tag in raw) {
    final clean = tag.trim().toLowerCase();
    if (clean.isEmpty || clean.length > 30 || !seen.add(clean)) continue;
    out.add(clean);
    if (out.length == 10) break;
  }
  return out;
}

// ---------------------------------------------------------------------
// Gig building blocks: extras, FAQs, buyer requirements
// ---------------------------------------------------------------------

class GigExtra {
  const GigExtra({
    required this.id,
    required this.title,
    required this.price,
    this.description = '',
    this.extraDays = 0,
  });
  final String id;
  final String title;
  final String description;
  final int price;
  final int extraDays;

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'description': description,
    'price': price,
    'extraDays': extraDays,
  };

  factory GigExtra.fromMap(Map<dynamic, dynamic> map) => GigExtra(
    id: map['id']?.toString() ?? '',
    title: map['title']?.toString() ?? '',
    description: map['description']?.toString() ?? '',
    price: (map['price'] as num?)?.toInt() ?? 0,
    extraDays: (map['extraDays'] as num?)?.toInt() ?? 0,
  );
}

class GigFaq {
  const GigFaq({required this.question, required this.answer});
  final String question;
  final String answer;
  Map<String, dynamic> toMap() => {'question': question, 'answer': answer};
  factory GigFaq.fromMap(Map<dynamic, dynamic> map) => GigFaq(
    question: map['question']?.toString() ?? '',
    answer: map['answer']?.toString() ?? '',
  );
}

/// One question the buyer must answer when ordering. [type] is
/// 'text' (free text) or 'choice' (pick one of [options]).
class GigRequirement {
  const GigRequirement({
    required this.question,
    this.required = true,
    this.type = 'text',
    this.options = const [],
  });
  final String question;
  final bool required;
  final String type;
  final List<String> options;

  Map<String, dynamic> toMap() => {
    'question': question,
    'required': required,
    'type': type,
    'options': options,
  };

  factory GigRequirement.fromMap(Map<dynamic, dynamic> map) => GigRequirement(
    question: map['question']?.toString() ?? '',
    required: map['required'] as bool? ?? true,
    type: map['type'] == 'choice' ? 'choice' : 'text',
    options: (map['options'] as List? ?? const [])
        .map((o) => o.toString())
        .where((o) => o.trim().isNotEmpty)
        .toList(),
  );
}

List<GigExtra> extrasFromStored(Object? raw) => raw is List
    ? raw
          .whereType<Map>()
          .map(GigExtra.fromMap)
          .where((e) => e.title.trim().isNotEmpty && e.price > 0)
          .take(10)
          .toList()
    : const [];

List<GigFaq> faqsFromStored(Object? raw) => raw is List
    ? raw
          .whereType<Map>()
          .map(GigFaq.fromMap)
          .where(
            (f) => f.question.trim().isNotEmpty && f.answer.trim().isNotEmpty,
          )
          .take(10)
          .toList()
    : const [];

List<GigRequirement> requirementsFromStored(Object? raw) => raw is List
    ? raw
          .whereType<Map>()
          .map(GigRequirement.fromMap)
          .where((r) => r.question.trim().isNotEmpty)
          .take(10)
          .toList()
    : const [];

// ---------------------------------------------------------------------
// Packages: migration for legacy gigs
// ---------------------------------------------------------------------

/// Packages for a gig document. Stored tiers win when valid; legacy
/// gigs with no (or invalid) `packages` field derive Basic /
/// Standard / Premium from their stored base price + delivery days.
List<GigPackage> packagesForGig({
  required Object? storedPackages,
  required int price,
  required int deliveryDays,
}) => packagesFromStored(storedPackages, price, deliveryDays);

/// "From PKR X" price: the cheapest package, never a stored claim.
int fromPrice(List<GigPackage> packages) => packages.isEmpty
    ? 0
    : packages.map((p) => p.price).reduce((a, b) => a < b ? a : b);

int orderTotal(GigPackage package, Iterable<GigExtra> extras) =>
    package.price + extras.fold(0, (sum, e) => sum + e.price);

int orderDeliveryDays(GigPackage package, Iterable<GigExtra> extras) =>
    package.deliveryDays + extras.fold(0, (sum, e) => sum + e.extraDays);

String formatPkr(int amount) {
  final digits = amount.abs().toString();
  final buffer = StringBuffer(amount < 0 ? '-PKR ' : 'PKR ');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Accepts DateTime, epoch millis, ISO strings and Firestore
/// Timestamps (duck-typed via toDate) without importing Firebase.
DateTime? dateFromStored(Object? value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is num) return DateTime.fromMillisecondsSinceEpoch(value.toInt());
  if (value is String) return DateTime.tryParse(value);
  try {
    final result = (value as dynamic).toDate();
    return result is DateTime ? result : null;
  } catch (_) {
    return null;
  }
}

// ---------------------------------------------------------------------
// Marketplace gig (read model over the public `gigs` collection)
// ---------------------------------------------------------------------

class MarketplaceGig {
  const MarketplaceGig({
    required this.id,
    required this.sellerId,
    required this.sellerName,
    required this.title,
    required this.category,
    required this.description,
    required this.price,
    required this.deliveryDays,
    required this.packages,
    this.subcategory = '',
    this.tags = const [],
    this.imageUrl = '',
    this.gallery = const [],
    this.extras = const [],
    this.faqs = const [],
    this.requirements = const [],
    this.isActive = true,
    this.views = 0,
    this.savesCount = 0,
    this.applicationsCount = 0,
    this.createdAt,
  });

  final String id;
  final String sellerId;
  final String sellerName;
  final String title;
  final String category;
  final String subcategory;
  final List<String> tags;
  final String description;

  /// Base (Basic) price as stored; display uses [fromPriceValue].
  final int price;
  final int deliveryDays;
  final List<GigPackage> packages;
  final String imageUrl;

  /// Real uploaded gallery URLs; falls back to [imageUrl] only.
  final List<String> gallery;
  final List<GigExtra> extras;
  final List<GigFaq> faqs;
  final List<GigRequirement> requirements;
  final bool isActive;

  /// Real counters maintained by the app; shown only when > 0.
  final int views;
  final int savesCount;
  final int applicationsCount;
  final DateTime? createdAt;

  int get fromPriceValue => fromPrice(packages);
  List<String> get galleryUrls =>
      gallery.where((u) => u.trim().isNotEmpty).toList().isEmpty
      ? (imageUrl.trim().isEmpty ? const [] : [imageUrl])
      : gallery.where((u) => u.trim().isNotEmpty).toList();

  GigPackage packageByName(String name) => packages.firstWhere(
    (p) => p.name == name,
    orElse: () => packages.length > 1 ? packages[1] : packages.first,
  );

  /// Maps a `gigs/{id}` document. Also tolerates post-shaped legacy
  /// documents (authorId/authorName/text/mediaUrl) so older gig posts
  /// still render instead of disappearing.
  factory MarketplaceGig.fromMap(String id, Map<String, dynamic> map) {
    final price = (map['price'] as num?)?.toInt() ?? 0;
    final deliveryDays = (map['deliveryDays'] as num?)?.toInt() ?? 3;
    final category = map['category']?.toString() ?? '';
    final imageUrl = (map['imageUrl'] ?? map['mediaUrl'] ?? '').toString();
    return MarketplaceGig(
      id: id,
      sellerId: (map['ownerId'] ?? map['sellerId'] ?? map['authorId'] ?? '')
          .toString(),
      sellerName:
          (map['ownerName'] ?? map['sellerName'] ?? map['authorName'] ?? '')
              .toString(),
      title: (map['title'] ?? '').toString(),
      category: isMarketplaceCategory(category)
          ? category
          : marketplaceCategories.first,
      subcategory: (map['subcategory'] ?? '').toString(),
      tags: normalizeTags(
        (map['tags'] as List? ?? const []).map((t) => t.toString()),
      ),
      description: (map['description'] ?? map['text'] ?? '').toString(),
      price: price,
      deliveryDays: deliveryDays,
      packages: packagesForGig(
        storedPackages: map['packages'],
        price: price,
        deliveryDays: deliveryDays,
      ),
      imageUrl: imageUrl,
      gallery: (map['gallery'] as List? ?? const [])
          .map((u) => u.toString())
          .where((u) => u.trim().isNotEmpty)
          .take(6)
          .toList(),
      extras: extrasFromStored(map['extras']),
      faqs: faqsFromStored(map['faqs']),
      requirements: requirementsFromStored(map['requirements']),
      isActive: map['isActive'] as bool? ?? true,
      views: (map['views'] as num?)?.toInt() ?? 0,
      savesCount: (map['savesCount'] as num?)?.toInt() ?? 0,
      applicationsCount: (map['applicationsCount'] as num?)?.toInt() ?? 0,
      createdAt: dateFromStored(map['createdAt']),
    );
  }
}

// ---------------------------------------------------------------------
// Reviews + rating aggregate (real reviews only)
// ---------------------------------------------------------------------

class OrderReview {
  const OrderReview({
    required this.id,
    required this.reviewerId,
    required this.revieweeId,
    required this.rating,
    required this.text,
    this.orderId = '',
    this.gigId = '',
    this.reviewerName = '',
    this.communication = 0,
    this.serviceAsDescribed = 0,
    this.recommend = 0,
    this.createdAt,
  });

  final String id;
  final String orderId;
  final String gigId;
  final String reviewerId;
  final String reviewerName;

  /// The seller being reviewed.
  final String revieweeId;

  /// Overall 1..5. Subscores are 0 when the reviewer did not give
  /// them (legacy application reviews) and are excluded from the
  /// subscore averages instead of counting as zero stars.
  final int rating;
  final int communication;
  final int serviceAsDescribed;
  final int recommend;
  final String text;
  final DateTime? createdAt;

  factory OrderReview.fromMap(String id, Map<String, dynamic> map) =>
      OrderReview(
        id: id,
        orderId: (map['orderId'] ?? '').toString(),
        gigId: (map['gigId'] ?? '').toString(),
        reviewerId: (map['reviewerId'] ?? '').toString(),
        reviewerName: (map['reviewerName'] ?? '').toString(),
        revieweeId: (map['revieweeId'] ?? '').toString(),
        rating: (map['rating'] as num?)?.toInt() ?? 0,
        communication: (map['communication'] as num?)?.toInt() ?? 0,
        serviceAsDescribed: (map['serviceAsDescribed'] as num?)?.toInt() ?? 0,
        recommend: (map['recommend'] as num?)?.toInt() ?? 0,
        text: (map['text'] ?? '').toString(),
        createdAt: dateFromStored(map['createdAt']),
      );
}

class RatingAggregate {
  const RatingAggregate({
    required this.count,
    required this.average,
    required this.communicationAverage,
    required this.serviceAverage,
    required this.recommendAverage,
    required this.distribution,
  });

  static const empty = RatingAggregate(
    count: 0,
    average: 0,
    communicationAverage: 0,
    serviceAverage: 0,
    recommendAverage: 0,
    distribution: {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
  );

  final int count;
  final double average;
  final double communicationAverage;
  final double serviceAverage;
  final double recommendAverage;

  /// Star value (5..1) -> number of real reviews with that rating.
  final Map<int, int> distribution;

  bool get hasReviews => count > 0;
}

/// Aggregates ONLY the reviews passed in. Invalid ratings (outside
/// 1..5) are ignored; subscores average over reviews that have them.
RatingAggregate aggregateReviews(Iterable<OrderReview> reviews) {
  final valid = reviews.where((r) => r.rating >= 1 && r.rating <= 5).toList();
  if (valid.isEmpty) return RatingAggregate.empty;
  double avgOf(int Function(OrderReview) pick) {
    final values = valid.map(pick).where((v) => v >= 1 && v <= 5).toList();
    if (values.isEmpty) return 0;
    return values.fold(0, (a, b) => a + b) / values.length;
  }

  final distribution = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
  for (final r in valid) {
    distribution[r.rating] = distribution[r.rating]! + 1;
  }
  return RatingAggregate(
    count: valid.length,
    average: avgOf((r) => r.rating),
    communicationAverage: avgOf((r) => r.communication),
    serviceAverage: avgOf((r) => r.serviceAsDescribed),
    recommendAverage: avgOf((r) => r.recommend),
    distribution: distribution,
  );
}

String? validateOrderReview({
  required int rating,
  required int communication,
  required int serviceAsDescribed,
  required int recommend,
  required String text,
}) {
  bool bad(int v) => v < 1 || v > 5;
  if (bad(rating)) return 'Please choose an overall rating.';
  if (bad(communication) || bad(serviceAsDescribed) || bad(recommend)) {
    return 'Please rate communication, service as described and recommend.';
  }
  if (text.trim().length < 3) return 'Please write a short review.';
  if (text.trim().length > 500) return 'Review must be 500 characters or less.';
  return null;
}

// ---------------------------------------------------------------------
// Browse: filter + sort
// ---------------------------------------------------------------------

enum MarketplaceSort { newest, priceLow, priceHigh, bestRated, mostReviewed }

extension MarketplaceSortLabel on MarketplaceSort {
  String get label => switch (this) {
    MarketplaceSort.newest => 'Newest first',
    MarketplaceSort.priceLow => 'Price: low to high',
    MarketplaceSort.priceHigh => 'Price: high to low',
    MarketplaceSort.bestRated => 'Best rated',
    MarketplaceSort.mostReviewed => 'Most reviewed',
  };
}

/// Filters and sorts real gigs. Rating sorts use [aggregates] built
/// from real reviews; gigs with no reviews always rank below gigs
/// with reviews instead of pretending to have a score.
List<MarketplaceGig> filterMarketplaceGigs(
  List<MarketplaceGig> gigs, {
  String query = '',
  String category = 'All',
  String subcategory = '',
  int? maxFromPrice,
  MarketplaceSort sort = MarketplaceSort.newest,
  Map<String, RatingAggregate> aggregates = const {},
}) {
  final q = query.trim().toLowerCase();
  final visible = gigs.where((g) {
    if (!g.isActive) return false;
    if (category != 'All' && g.category != category) return false;
    if (subcategory.isNotEmpty && g.subcategory != subcategory) return false;
    if (maxFromPrice != null && g.fromPriceValue > maxFromPrice) return false;
    if (q.isEmpty) return true;
    final haystack =
        '${g.title} ${g.category} ${g.subcategory} ${g.description} '
                '${g.sellerName} ${g.tags.join(' ')}'
            .toLowerCase();
    return q.split(RegExp(r'\s+')).every(haystack.contains);
  }).toList();

  RatingAggregate agg(MarketplaceGig g) =>
      aggregates[g.id] ?? RatingAggregate.empty;
  int byNewest(MarketplaceGig a, MarketplaceGig b) =>
      (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0));

  visible.sort(switch (sort) {
    MarketplaceSort.newest => byNewest,
    MarketplaceSort.priceLow => (a, b) => a.fromPriceValue.compareTo(
      b.fromPriceValue,
    ),
    MarketplaceSort.priceHigh => (a, b) => b.fromPriceValue.compareTo(
      a.fromPriceValue,
    ),
    MarketplaceSort.bestRated => (a, b) {
      final ra = agg(a), rb = agg(b);
      if (ra.hasReviews != rb.hasReviews) return ra.hasReviews ? -1 : 1;
      final byAverage = rb.average.compareTo(ra.average);
      return byAverage != 0 ? byAverage : rb.count.compareTo(ra.count);
    },
    MarketplaceSort.mostReviewed => (a, b) {
      final byCount = agg(b).count.compareTo(agg(a).count);
      return byCount != 0 ? byCount : byNewest(a, b);
    },
  });
  return visible;
}

// ---------------------------------------------------------------------
// Orders: status lifecycle + escrow payment states
// ---------------------------------------------------------------------

/// Stored order statuses.
abstract final class OrderStatus {
  static const pendingPayment = 'pending_payment';
  static const pendingVerification = 'pending_verification';
  static const inProgress = 'in_progress';
  static const delivered = 'delivered';
  static const revisionRequested = 'revision_requested';
  static const completed = 'completed';
  static const disputed = 'disputed';
  static const cancelled = 'cancelled';
  static const refunded = 'refunded';

  static const all = [
    pendingPayment,
    pendingVerification,
    inProgress,
    delivered,
    revisionRequested,
    completed,
    disputed,
    cancelled,
    refunded,
  ];
  static const terminal = [completed, cancelled, refunded];
  static const active = [inProgress, delivered, revisionRequested, disputed];
}

String orderStatusLabel(String status) => switch (status) {
  OrderStatus.pendingPayment => 'Awaiting payment',
  OrderStatus.pendingVerification => 'Payment verification',
  OrderStatus.inProgress => 'In progress',
  OrderStatus.delivered => 'Delivered',
  OrderStatus.revisionRequested => 'Revision requested',
  OrderStatus.completed => 'Completed',
  OrderStatus.disputed => 'Disputed',
  OrderStatus.cancelled => 'Cancelled',
  OrderStatus.refunded => 'Refunded',
  _ => status,
};

/// Escrow payment states (manual JazzCash/Easypaisa + admin verify):
/// pending -> pending_verification -> funded -> released | refunded.
abstract final class OrderPaymentStatus {
  static const pending = 'pending';
  static const pendingVerification = 'pending_verification';
  static const funded = 'funded';
  static const released = 'released';
  static const refunded = 'refunded';
}

String orderPaymentLabel(String status) => switch (status) {
  OrderPaymentStatus.pending => 'Payment pending',
  OrderPaymentStatus.pendingVerification => 'Verifying payment',
  OrderPaymentStatus.funded => 'Funded (in escrow)',
  OrderPaymentStatus.released => 'Released to seller',
  OrderPaymentStatus.refunded => 'Refunded to buyer',
  _ => status,
};

enum OrderActor { buyer, seller, admin, system }

/// Who may move an order between statuses. Mirrored in
/// firestore.rules (`orders` match) — keep the two in sync.
///
/// pending_payment      -> pending_verification  buyer submits TID
/// pending_payment      -> cancelled             buyer or seller
/// pending_verification -> in_progress           admin verifies TID
/// pending_verification -> pending_payment       admin rejects TID
/// pending_verification -> cancelled             admin
/// in_progress          -> delivered             seller delivers
/// in_progress          -> disputed              buyer or seller
/// in_progress          -> cancelled             seller or admin
/// delivered            -> completed             buyer accepts, or
///                                               admin/system auto-complete
/// delivered            -> revision_requested    buyer (revisions left)
/// delivered            -> disputed              buyer or seller
/// revision_requested   -> delivered             seller redelivers
/// revision_requested   -> disputed              buyer or seller
/// disputed             -> completed             admin resolves for seller
/// disputed             -> refunded              admin resolves for buyer
/// disputed             -> in_progress           admin resumes work
bool canTransitionOrder(String from, String to, OrderActor actor) {
  bool anyOf(List<OrderActor> actors) => actors.contains(actor);
  return switch ((from, to)) {
    (OrderStatus.pendingPayment, OrderStatus.pendingVerification) =>
      actor == OrderActor.buyer,
    (OrderStatus.pendingPayment, OrderStatus.cancelled) => anyOf([
      OrderActor.buyer,
      OrderActor.seller,
      OrderActor.admin,
    ]),
    (OrderStatus.pendingVerification, OrderStatus.inProgress) =>
      actor == OrderActor.admin,
    (OrderStatus.pendingVerification, OrderStatus.pendingPayment) =>
      actor == OrderActor.admin,
    (OrderStatus.pendingVerification, OrderStatus.cancelled) =>
      actor == OrderActor.admin,
    (OrderStatus.inProgress, OrderStatus.delivered) =>
      actor == OrderActor.seller,
    (OrderStatus.inProgress, OrderStatus.disputed) => anyOf([
      OrderActor.buyer,
      OrderActor.seller,
    ]),
    (OrderStatus.inProgress, OrderStatus.cancelled) => anyOf([
      OrderActor.seller,
      OrderActor.admin,
    ]),
    (OrderStatus.delivered, OrderStatus.completed) => anyOf([
      OrderActor.buyer,
      OrderActor.admin,
      OrderActor.system,
    ]),
    (OrderStatus.delivered, OrderStatus.revisionRequested) =>
      actor == OrderActor.buyer,
    (OrderStatus.delivered, OrderStatus.disputed) => anyOf([
      OrderActor.buyer,
      OrderActor.seller,
    ]),
    (OrderStatus.revisionRequested, OrderStatus.delivered) =>
      actor == OrderActor.seller,
    (OrderStatus.revisionRequested, OrderStatus.disputed) => anyOf([
      OrderActor.buyer,
      OrderActor.seller,
    ]),
    (OrderStatus.disputed, OrderStatus.completed) => actor == OrderActor.admin,
    (OrderStatus.disputed, OrderStatus.refunded) => actor == OrderActor.admin,
    (OrderStatus.disputed, OrderStatus.inProgress) => actor == OrderActor.admin,
    _ => false,
  };
}

/// Buyer may ask for a revision only while the package still has
/// revisions left (revisionsUsed < revisionsAllowed).
bool canRequestRevision({
  required String status,
  required int revisionsUsed,
  required int revisionsAllowed,
}) => status == OrderStatus.delivered && revisionsUsed < revisionsAllowed;

/// Days a buyer has to accept or request a revision before a
/// delivered order may auto-complete.
const autoCompleteAfterDays = 3;

bool isAutoCompleteEligible({
  required String status,
  required String paymentStatus,
  required DateTime? deliveredAt,
  required DateTime now,
}) =>
    status == OrderStatus.delivered &&
    paymentStatus == OrderPaymentStatus.funded &&
    deliveredAt != null &&
    !now.isBefore(deliveredAt.add(const Duration(days: autoCompleteAfterDays)));

DateTime? autoCompleteAt(DateTime? deliveredAt) =>
    deliveredAt?.add(const Duration(days: autoCompleteAfterDays));

// ---------------------------------------------------------------------
// Delivery countdown
// ---------------------------------------------------------------------

Duration? timeLeft({required DateTime? dueAt, required DateTime now}) =>
    dueAt?.difference(now);

bool isLate({required DateTime? dueAt, required DateTime now}) {
  final left = timeLeft(dueAt: dueAt, now: now);
  return left != null && left.isNegative;
}

String formatCountdown({required DateTime? dueAt, required DateTime now}) {
  final left = timeLeft(dueAt: dueAt, now: now);
  if (left == null) return 'No deadline yet';
  final overdue = left.isNegative;
  final total = left.abs();
  final days = total.inDays;
  final hours = total.inHours % 24;
  final minutes = total.inMinutes % 60;
  final core = days > 0
      ? '${days}d ${hours}h'
      : hours > 0
      ? '${hours}h ${minutes}m'
      : minutes > 0
      ? '${minutes}m'
      : 'under 1m';
  return overdue ? '$core overdue' : '$core left';
}

/// 0..1 elapsed share of the delivery window; 0 without a window.
double deliveryProgress({
  required DateTime? startedAt,
  required DateTime? dueAt,
  required DateTime now,
}) {
  if (startedAt == null || dueAt == null) return 0;
  final total = dueAt.difference(startedAt).inSeconds;
  if (total <= 0) return now.isBefore(dueAt) ? 0 : 1;
  final elapsed = now.difference(startedAt).inSeconds;
  return (elapsed / total).clamp(0, 1).toDouble();
}

// ---------------------------------------------------------------------
// Order model
// ---------------------------------------------------------------------

class OrderEvent {
  const OrderEvent({
    required this.status,
    this.at,
    this.note = '',
    this.actorId = '',
  });
  final String status;
  final DateTime? at;
  final String note;
  final String actorId;

  Map<String, dynamic> toMap() => {
    'status': status,
    'at': at?.millisecondsSinceEpoch,
    'note': note,
    'actorId': actorId,
  };

  factory OrderEvent.fromMap(Map<dynamic, dynamic> map) => OrderEvent(
    status: (map['status'] ?? '').toString(),
    at: dateFromStored(map['at']),
    note: (map['note'] ?? '').toString(),
    actorId: (map['actorId'] ?? '').toString(),
  );
}

class MarketplaceOrder {
  const MarketplaceOrder({
    required this.id,
    required this.gigId,
    required this.gigTitle,
    required this.buyerId,
    required this.buyerName,
    required this.sellerId,
    required this.sellerName,
    required this.packageName,
    required this.packagePrice,
    required this.total,
    required this.deliveryDays,
    required this.revisionsAllowed,
    this.status = OrderStatus.pendingPayment,
    this.paymentStatus = OrderPaymentStatus.pending,
    this.extras = const [],
    this.requirementAnswers = const {},
    this.revisionsUsed = 0,
    this.paymentMethod = '',
    this.payerNumber = '',
    this.tid = '',
    this.screenshotUrl = '',
    this.deliveryMessage = '',
    this.deliveryAttachmentUrl = '',
    this.revisionNote = '',
    this.disputeReason = '',
    this.resolutionNote = '',
    this.timeline = const [],
    this.createdAt,
    this.startedAt,
    this.dueAt,
    this.deliveredAt,
    this.completedAt,
    this.briefId = '',
    this.offerId = '',
  });

  final String id;
  final String gigId;
  final String gigTitle;
  final String buyerId;
  final String buyerName;
  final String sellerId;
  final String sellerName;
  final String packageName;
  final int packagePrice;
  final List<GigExtra> extras;

  /// Package + extras, in PKR. This is the escrow amount.
  final int total;
  final int deliveryDays;
  final int revisionsAllowed;
  final int revisionsUsed;
  final String status;
  final String paymentStatus;
  final Map<String, String> requirementAnswers;

  /// Manual escrow proof (JazzCash/Easypaisa), empty until submitted.
  final String paymentMethod;
  final String payerNumber;
  final String tid;
  final String screenshotUrl;

  final String deliveryMessage;
  final String deliveryAttachmentUrl;
  final String revisionNote;
  final String disputeReason;
  final String resolutionNote;
  final List<OrderEvent> timeline;
  final DateTime? createdAt;

  /// Set when escrow is funded; dueAt = startedAt + deliveryDays.
  final DateTime? startedAt;
  final DateTime? dueAt;
  final DateTime? deliveredAt;
  final DateTime? completedAt;

  /// Set when the order came from an accepted buyer-brief offer.
  final String briefId;
  final String offerId;

  bool get isTerminal => OrderStatus.terminal.contains(status);
  bool get isActive => OrderStatus.active.contains(status);
  bool get revisionsLeft => revisionsUsed < revisionsAllowed;

  factory MarketplaceOrder.fromMap(String id, Map<String, dynamic> map) {
    String s(String key) => (map[key] ?? '').toString();
    int n(String key) => (map[key] as num?)?.toInt() ?? 0;
    return MarketplaceOrder(
      id: id,
      gigId: s('gigId'),
      gigTitle: s('gigTitle'),
      buyerId: s('buyerId'),
      buyerName: s('buyerName'),
      sellerId: s('sellerId'),
      sellerName: s('sellerName'),
      packageName: s('packageName'),
      packagePrice: n('packagePrice'),
      extras: extrasFromStored(map['extras']),
      total: n('total'),
      deliveryDays: n('deliveryDays'),
      revisionsAllowed: n('revisionsAllowed'),
      revisionsUsed: n('revisionsUsed'),
      status: OrderStatus.all.contains(map['status'])
          ? map['status'] as String
          : OrderStatus.pendingPayment,
      paymentStatus: s('paymentStatus').isEmpty
          ? OrderPaymentStatus.pending
          : s('paymentStatus'),
      requirementAnswers: (map['requirementAnswers'] as Map? ?? const {}).map(
        (k, v) => MapEntry(k.toString(), v.toString()),
      ),
      paymentMethod: s('paymentMethod'),
      payerNumber: s('payerNumber'),
      tid: s('tid'),
      screenshotUrl: s('screenshotUrl'),
      deliveryMessage: s('deliveryMessage'),
      deliveryAttachmentUrl: s('deliveryAttachmentUrl'),
      revisionNote: s('revisionNote'),
      disputeReason: s('disputeReason'),
      resolutionNote: s('resolutionNote'),
      timeline: (map['timeline'] as List? ?? const [])
          .whereType<Map>()
          .map(OrderEvent.fromMap)
          .toList(),
      createdAt: dateFromStored(map['createdAt']),
      startedAt: dateFromStored(map['startedAt']),
      dueAt: dateFromStored(map['dueAt']),
      deliveredAt: dateFromStored(map['deliveredAt']),
      completedAt: dateFromStored(map['completedAt']),
      briefId: s('briefId'),
      offerId: s('offerId'),
    );
  }
}

/// Nobody may order their own gig.
String? validateNewOrder({
  required String buyerId,
  required String sellerId,
  required int total,
}) {
  if (buyerId.isEmpty) return 'Please sign in again.';
  if (buyerId == sellerId) return 'You cannot order your own gig.';
  if (total <= 0) return 'This package has no valid price.';
  return null;
}

/// Every required buyer requirement must be answered; choice answers
/// must be one of the offered options.
String? validateRequirementAnswers(
  List<GigRequirement> requirements,
  Map<String, String> answers,
) {
  for (final r in requirements) {
    final answer = (answers[r.question] ?? '').trim();
    if (r.required && answer.isEmpty) {
      return 'Please answer: ${r.question}';
    }
    if (answer.isNotEmpty &&
        r.type == 'choice' &&
        r.options.isNotEmpty &&
        !r.options.contains(answer)) {
      return 'Please choose an option for: ${r.question}';
    }
  }
  return null;
}

// ---------------------------------------------------------------------
// Seller earnings (real orders only)
// ---------------------------------------------------------------------

class SellerEarnings {
  const SellerEarnings({
    required this.earned,
    required this.inEscrow,
    required this.awaitingPayment,
    required this.completedOrders,
    required this.activeOrders,
    required this.cancelledOrders,
  });

  /// Sum of orders that completed or whose escrow was released.
  /// Each order counts once even when both are true.
  final int earned;

  /// Funded escrow on orders still being worked on / delivered.
  final int inEscrow;

  /// Orders placed but not yet funded (not money yet — shown apart).
  final int awaitingPayment;
  final int completedOrders;
  final int activeOrders;
  final int cancelledOrders;
}

SellerEarnings sellerEarnings(
  Iterable<MarketplaceOrder> orders,
  String sellerId,
) {
  var earned = 0, inEscrow = 0, awaiting = 0;
  var completed = 0, active = 0, cancelled = 0;
  for (final o in orders.where((o) => o.sellerId == sellerId)) {
    final isEarned =
        o.status == OrderStatus.completed ||
        o.paymentStatus == OrderPaymentStatus.released;
    if (isEarned) {
      earned += o.total;
      completed++;
    } else if (o.paymentStatus == OrderPaymentStatus.funded && o.isActive) {
      inEscrow += o.total;
    } else if (o.status == OrderStatus.pendingPayment ||
        o.status == OrderStatus.pendingVerification) {
      awaiting += o.total;
    }
    if (o.isActive) active++;
    if (o.status == OrderStatus.cancelled || o.status == OrderStatus.refunded) {
      cancelled++;
    }
  }
  return SellerEarnings(
    earned: earned,
    inEscrow: inEscrow,
    awaitingPayment: awaiting,
    completedOrders: completed,
    activeOrders: active,
    cancelledOrders: cancelled,
  );
}

// ---------------------------------------------------------------------
// Buyer briefs + seller offers
// ---------------------------------------------------------------------

abstract final class BriefStatus {
  static const open = 'open';
  static const awarded = 'awarded';
  static const closed = 'closed';
}

abstract final class OfferStatus {
  static const pending = 'pending';
  static const accepted = 'accepted';
  static const declined = 'declined';
  static const withdrawn = 'withdrawn';
}

class BuyerBrief {
  const BuyerBrief({
    required this.id,
    required this.buyerId,
    required this.buyerName,
    required this.title,
    required this.description,
    required this.category,
    required this.budgetMin,
    required this.budgetMax,
    required this.deliveryDays,
    this.status = BriefStatus.open,
    this.createdAt,
  });
  final String id;
  final String buyerId;
  final String buyerName;
  final String title;
  final String description;
  final String category;
  final int budgetMin;
  final int budgetMax;
  final int deliveryDays;
  final String status;
  final DateTime? createdAt;

  factory BuyerBrief.fromMap(String id, Map<String, dynamic> map) => BuyerBrief(
    id: id,
    buyerId: (map['buyerId'] ?? '').toString(),
    buyerName: (map['buyerName'] ?? '').toString(),
    title: (map['title'] ?? '').toString(),
    description: (map['description'] ?? '').toString(),
    category: (map['category'] ?? '').toString(),
    budgetMin: (map['budgetMin'] as num?)?.toInt() ?? 0,
    budgetMax: (map['budgetMax'] as num?)?.toInt() ?? 0,
    deliveryDays: (map['deliveryDays'] as num?)?.toInt() ?? 7,
    status: (map['status'] ?? BriefStatus.open).toString(),
    createdAt: dateFromStored(map['createdAt']),
  );
}

class BriefOffer {
  const BriefOffer({
    required this.id,
    required this.briefId,
    required this.sellerId,
    required this.sellerName,
    required this.message,
    required this.price,
    required this.deliveryDays,
    this.gigId = '',
    this.revisions = 1,
    this.status = OfferStatus.pending,
    this.createdAt,
  });
  final String id;
  final String briefId;
  final String sellerId;
  final String sellerName;
  final String gigId;
  final String message;
  final int price;
  final int deliveryDays;
  final int revisions;
  final String status;
  final DateTime? createdAt;

  factory BriefOffer.fromMap(String id, Map<String, dynamic> map) => BriefOffer(
    id: id,
    briefId: (map['briefId'] ?? '').toString(),
    sellerId: (map['sellerId'] ?? '').toString(),
    sellerName: (map['sellerName'] ?? '').toString(),
    gigId: (map['gigId'] ?? '').toString(),
    message: (map['message'] ?? '').toString(),
    price: (map['price'] as num?)?.toInt() ?? 0,
    deliveryDays: (map['deliveryDays'] as num?)?.toInt() ?? 7,
    revisions: (map['revisions'] as num?)?.toInt() ?? 1,
    status: (map['status'] ?? OfferStatus.pending).toString(),
    createdAt: dateFromStored(map['createdAt']),
  );
}

String? validateBrief({
  required String title,
  required String description,
  required String category,
  required int budgetMin,
  required int budgetMax,
  required int deliveryDays,
}) {
  if (title.trim().length < 10 || title.trim().length > 120) {
    return 'Brief title must be 10-120 characters.';
  }
  if (description.trim().length < 30 || description.trim().length > 3000) {
    return 'Describe what you need in at least 30 characters.';
  }
  if (!isMarketplaceCategory(category)) return 'Please choose a category.';
  if (budgetMin < 500 || budgetMax < budgetMin || budgetMax > 10000000) {
    return 'Budget must start at PKR 500 and the maximum must cover the minimum.';
  }
  if (deliveryDays < 1 || deliveryDays > 60) {
    return 'Delivery time must be 1-60 days.';
  }
  return null;
}

String? validateOffer({
  required String message,
  required int price,
  required int deliveryDays,
  required int revisions,
  required String sellerId,
  required String briefBuyerId,
}) {
  if (sellerId == briefBuyerId) {
    return 'You cannot send an offer on your own brief.';
  }
  if (message.trim().length < 20 || message.trim().length > 1500) {
    return 'Your offer message must be 20-1500 characters.';
  }
  if (price < 500 || price > 10000000) {
    return 'Offer price must be between PKR 500 and 10,000,000.';
  }
  if (deliveryDays < 1 || deliveryDays > 60) {
    return 'Delivery time must be 1-60 days.';
  }
  if (revisions < 0 || revisions > 10) return 'Revisions must be 0-10.';
  return null;
}

/// Offer decisions: buyer accepts/declines a pending offer on their
/// brief; the seller may withdraw their own pending offer.
bool canTransitionOffer(
  String from,
  String to, {
  required bool actorIsBuyer,
  required bool actorIsSeller,
}) {
  if (from != OfferStatus.pending) return false;
  return switch (to) {
    OfferStatus.accepted || OfferStatus.declined => actorIsBuyer,
    OfferStatus.withdrawn => actorIsSeller,
    _ => false,
  };
}

// ---------------------------------------------------------------------
// Create-gig draft validation (6-step wizard)
// ---------------------------------------------------------------------

String? validateGigDraft({
  required String title,
  required String category,
  required String subcategory,
  required List<String> tags,
  required String description,
  required List<GigPackage> packages,
  required List<GigExtra> extras,
  required List<GigFaq> faqs,
  required List<GigRequirement> requirements,
}) {
  if (title.trim().length < 15 || title.trim().length > 120) {
    return 'Gig title must be 15-120 characters. Start with "I will ...".';
  }
  if (!isMarketplaceCategory(category)) return 'Please choose a category.';
  if (subcategory.isNotEmpty &&
      !subcategoriesFor(category).contains(subcategory)) {
    return 'Please choose a subcategory of $category.';
  }
  if (tags.length > 10) return 'Use at most 10 tags.';
  if (description.trim().length < 120 || description.trim().length > 3000) {
    return 'About this gig must be 120-3000 characters.';
  }
  final packageError = validatePackages(packages);
  if (packageError != null) return packageError;
  for (final p in packages) {
    if (p.revisions < 0 || p.revisions > 10) {
      return '${p.name} revisions must be 0-10.';
    }
  }
  if (extras.length > 10) return 'Use at most 10 gig extras.';
  for (final e in extras) {
    if (e.title.trim().isEmpty || e.title.trim().length > 80) {
      return 'Each extra needs a title of up to 80 characters.';
    }
    if (e.price < 100 || e.price > 500000) {
      return 'Extra "${e.title}" price must be PKR 100-500,000.';
    }
    if (e.extraDays < 0 || e.extraDays > 30) {
      return 'Extra "${e.title}" extra days must be 0-30.';
    }
  }
  if (faqs.length > 10) return 'Use at most 10 FAQs.';
  for (final f in faqs) {
    if (f.question.trim().isEmpty || f.answer.trim().isEmpty) {
      return 'Every FAQ needs both a question and an answer.';
    }
  }
  if (requirements.length > 10) return 'Use at most 10 buyer requirements.';
  for (final r in requirements) {
    if (r.question.trim().isEmpty) {
      return 'Every buyer requirement needs a question.';
    }
    if (r.type == 'choice' && r.options.length < 2) {
      return 'Choice requirement "${r.question}" needs at least 2 options.';
    }
  }
  return null;
}

/// Normalizes a Pakistani mobile number to 03XXXXXXXXX, or null when
/// it is not a plausible JazzCash/Easypaisa number.
String? normalizePkMobileNumber(String raw) {
  var digits = raw.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.startsWith('+92')) digits = '0${digits.substring(3)}';
  if (digits.startsWith('92') && digits.length == 12) {
    digits = '0${digits.substring(2)}';
  }
  return RegExp(r'^03[0-9]{9}$').hasMatch(digits) ? digits : null;
}
