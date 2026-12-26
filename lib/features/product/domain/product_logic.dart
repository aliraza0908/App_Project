/// Product-level domain logic for Talaash: seller levels, gig
/// packages, teacher endorsements, premium plans, order milestones,
/// gig analytics and skill alerts.
///
/// Pure Dart, no Firebase imports, so every rule here is unit-tested
/// and the same thresholds are mirrored in firestore.rules where the
/// server must enforce them (nobody can grant themselves a tick,
/// level, endorsement or premium).
library;

// ---------------------------------------------------------------------
// Seller levels (Fiverr-style, computed from real orders + reviews)
// ---------------------------------------------------------------------

enum SellerLevel { newSeller, rising, pro }

extension SellerLevelLabel on SellerLevel {
  String get label => switch (this) {
        SellerLevel.newSeller => 'New Seller',
        SellerLevel.rising => 'Rising Talent',
        SellerLevel.pro => 'Pro Seller',
      };
  String get stored => switch (this) {
        SellerLevel.newSeller => 'new',
        SellerLevel.rising => 'rising',
        SellerLevel.pro => 'pro',
      };
}

/// Level is EARNED, never self-assigned:
/// - Pro:    10+ completed orders and average rating >= 4.7 (5+ reviews)
/// - Rising: 3+ completed orders and average rating >= 4.5
/// - New:    everyone else
SellerLevel sellerLevel({
  required int completedOrders,
  required double ratingAverage,
  required int ratingCount,
}) {
  if (completedOrders >= 10 && ratingCount >= 5 && ratingAverage >= 4.7) {
    return SellerLevel.pro;
  }
  if (completedOrders >= 3 && ratingAverage >= 4.5) {
    return SellerLevel.rising;
  }
  return SellerLevel.newSeller;
}

/// Completed orders for one user from application records. An order
/// counts for the applicant (the seller who delivered) once the
/// application status is Completed.
int completedOrdersFor(
  Iterable<({String? applicantId, String status})> applications,
  String uid,
) =>
    applications
        .where((a) => a.applicantId == uid && a.status == 'Completed')
        .length;

// ---------------------------------------------------------------------
// Gig packages (Basic / Standard / Premium)
// ---------------------------------------------------------------------

class GigPackage {
  const GigPackage({
    required this.name,
    required this.price,
    required this.deliveryDays,
    required this.features,
    this.revisions = 1,
  });

  /// 'Basic' | 'Standard' | 'Premium'
  final String name;
  final int price;
  final int deliveryDays;
  final List<String> features;
  final int revisions;

  Map<String, dynamic> toMap() => {
        'name': name,
        'price': price,
        'deliveryDays': deliveryDays,
        'features': features,
        'revisions': revisions,
      };

  factory GigPackage.fromMap(Map<dynamic, dynamic> map) => GigPackage(
        name: map['name'] as String? ?? 'Basic',
        price: (map['price'] as num?)?.toInt() ?? 0,
        deliveryDays: (map['deliveryDays'] as num?)?.toInt() ?? 1,
        features: (map['features'] as List? ?? const [])
            .map((f) => f.toString())
            .toList(),
        revisions: (map['revisions'] as num?)?.toInt() ?? 1,
      );
}

const gigPackageNames = ['Basic', 'Standard', 'Premium'];

/// Sensible three tiers derived from the gig's base price/delivery,
/// used when a gig has no custom packages saved yet. The seller can
/// edit them in the gig form; buyers always see real stored tiers.
List<GigPackage> defaultPackages(int basePrice, int baseDays) {
  int round100(int v) => ((v + 99) ~/ 100) * 100;
  return [
    GigPackage(
      name: 'Basic',
      price: basePrice,
      deliveryDays: baseDays,
      revisions: 1,
      features: const ['Core deliverable', '1 revision', 'Chat support'],
    ),
    GigPackage(
      name: 'Standard',
      price: round100((basePrice * 1.8).round()),
      deliveryDays: baseDays + 2,
      revisions: 2,
      features: const [
        'Everything in Basic',
        '2 revisions',
        'Source files included',
        'Priority chat support',
      ],
    ),
    GigPackage(
      name: 'Premium',
      price: round100((basePrice * 3).round()),
      deliveryDays: baseDays + 4,
      revisions: 3,
      features: const [
        'Everything in Standard',
        '3 revisions',
        'Fast-track queue',
        '30 days post-delivery support',
      ],
    ),
  ];
}

/// Returns an error message, or null when the tiers are sellable:
/// exactly Basic/Standard/Premium, prices strictly increasing,
/// delivery 1-60 days, at least one feature each.
String? validatePackages(List<GigPackage> packages) {
  if (packages.length != 3) return 'A gig needs Basic, Standard and Premium packages.';
  for (var i = 0; i < 3; i++) {
    final p = packages[i];
    if (p.name != gigPackageNames[i]) return 'Packages must be Basic, Standard, Premium in order.';
    if (p.price < 500 || p.price > 500000) {
      return '${p.name} price must be between PKR 500 and 500,000.';
    }
    if (p.deliveryDays < 1 || p.deliveryDays > 60) {
      return '${p.name} delivery must be 1-60 days.';
    }
    if (p.features.where((f) => f.trim().isNotEmpty).isEmpty) {
      return '${p.name} needs at least one feature.';
    }
    if (i > 0 && p.price <= packages[i - 1].price) {
      return 'Each higher package must cost more than the one below it.';
    }
  }
  return null;
}

List<GigPackage> packagesFromStored(Object? raw, int basePrice, int baseDays) {
  if (raw is List && raw.length == 3) {
    final parsed = raw
        .whereType<Map>()
        .map(GigPackage.fromMap)
        .toList();
    if (parsed.length == 3 && validatePackages(parsed) == null) return parsed;
  }
  return defaultPackages(basePrice, baseDays);
}

// ---------------------------------------------------------------------
// Teacher endorsements
// ---------------------------------------------------------------------

/// A student asks a teacher (or admin) to endorse one skill. The
/// endorser approves or declines; only approved endorsements show as
/// badges. Nobody can endorse themselves.
bool canRequestEndorsement({
  required String requesterId,
  required String endorserId,
  required String skill,
}) =>
    requesterId.isNotEmpty &&
    endorserId.isNotEmpty &&
    requesterId != endorserId &&
    skill.trim().length >= 2 &&
    skill.trim().length <= 60;

bool canDecideEndorsement({
  required String actorId,
  required String studentId,
  required String endorserId,
  required bool actorIsAdmin,
  required String status,
}) =>
    status == 'pending' &&
    actorId != studentId &&
    (actorId == endorserId || actorIsAdmin);

// ---------------------------------------------------------------------
// Premium subscription (manual JazzCash/Easypaisa + admin activation)
// ---------------------------------------------------------------------

class PremiumPlan {
  const PremiumPlan(this.id, this.name, this.pricePkr, this.days, this.perks);
  final String id;
  final String name;
  final int pricePkr;
  final int days;
  final List<String> perks;
}

/// Perks list ONLY what the app actually does today: the Premium
/// badge is rendered on the profile, talent search, member tiles and
/// gig pages (premiumUntil on the user doc). Matching, analytics and
/// escrow fees are NOT premium-gated or premium-weighted, so they are
/// not advertised here.
const premiumPlans = <PremiumPlan>[
  PremiumPlan('monthly', 'Premium Monthly', 999, 30, [
    'Premium badge on your profile',
    'Premium shown next to your name in talent search and on your gigs',
    '30 days of Premium',
  ]),
  PremiumPlan('semester', 'Premium Semester', 2499, 120, [
    'Everything in Monthly',
    '120 days of Premium (4 months)',
  ]),
];

PremiumPlan? premiumPlanById(String id) {
  for (final p in premiumPlans) {
    if (p.id == id) return p;
  }
  return null;
}

/// Premium lifecycle, same honest pattern as escrow:
/// pending_payment -> pending_verification -> active
///                                    \-> pending_payment (admin rejects)
/// active -> expired (date passed; computed, never self-set)
bool canTransitionPremium(String from, String to) => switch ((from, to)) {
      ('pending_payment', 'pending_verification') => true,
      ('pending_verification', 'active') => true,
      ('pending_verification', 'pending_payment') => true,
      ('active', 'expired') => true,
      _ => false,
    };

bool isPremiumActive(String status, DateTime? expiresAt, DateTime now) =>
    status == 'active' && expiresAt != null && expiresAt.isAfter(now);

DateTime premiumExpiry(DateTime activatedAt, PremiumPlan plan) =>
    activatedAt.add(Duration(days: plan.days));

// ---------------------------------------------------------------------
// Order milestones (inside order chat)
// ---------------------------------------------------------------------

/// proposed -> accepted -> completed
/// proposed -> declined
bool canTransitionMilestone(String from, String to) => switch ((from, to)) {
      ('proposed', 'accepted') => true,
      ('proposed', 'declined') => true,
      ('accepted', 'completed') => true,
      _ => false,
    };

String milestoneStatusLabel(String status) => switch (status) {
      'proposed' => 'Proposed',
      'accepted' => 'In progress',
      'completed' => 'Completed',
      'declined' => 'Declined',
      _ => status,
    };

// ---------------------------------------------------------------------
// Gig analytics + skill alerts
// ---------------------------------------------------------------------

class GigAnalytics {
  const GigAnalytics({
    required this.views,
    required this.applications,
    required this.saves,
  });
  final int views;
  final int applications;
  final int saves;

  /// Share of viewers who applied, 0-100. Zero views -> 0, never NaN.
  double get conversionPercent =>
      views <= 0 ? 0 : (applications / views * 100).clamp(0, 100).toDouble();
}

Set<String> skillWords(String skills) => skills
    .toLowerCase()
    .split(RegExp(r'[^a-z0-9+#.]+'))
    .where((w) => w.length >= 3)
    .toSet();

/// A new gig/project alerts a user when it overlaps their skills.
/// Used to write a real notification document for matching members.
bool matchesSkills({
  required String userSkills,
  required String title,
  required String description,
  required String category,
}) {
  final mine = skillWords(userSkills);
  if (mine.isEmpty) return false;
  final haystack = skillWords('$title $description $category');
  return mine.intersection(haystack).isNotEmpty;
}

// ---------------------------------------------------------------------
// Application roles + status transitions
// ---------------------------------------------------------------------

/// Who pays escrow for an application. Gig: the applicant is the
/// BUYER ordering the owner's gig, so the applicant pays. Project:
/// the owner is the client who posted the project, so the owner pays
/// the applicant (the student who will do the work). Opportunity
/// applications never involve money — nobody pays.
String? applicationPayerId({
  required String targetType,
  required String? applicantId,
  required String? ownerId,
}) => switch (targetType) {
  'gig' => applicantId,
  'opportunity' => null,
  _ => ownerId,
};

/// Who receives the money on release (the seller): gig owner for a
/// gig order, applicant for a project, nobody for an opportunity.
String? applicationSellerId({
  required String targetType,
  required String? applicantId,
  required String? ownerId,
}) => switch (targetType) {
  'gig' => ownerId,
  'opportunity' => null,
  _ => applicantId,
};

/// Gated application status flow:
///   Pending -> Shortlisted -> Accepted -> Completed
///   Pending/Shortlisted -> Rejected | Withdrawn (applicant withdraws)
///   Accepted -> Rejected only while escrow is still unpaid.
/// Completed requires escrow funded or released — except opportunity
/// applications (paymentStatus 'not_applicable'), which have no
/// escrow step at all. Rejected, Withdrawn and Completed are terminal.
bool canTransitionApplicationStatus(
  String from,
  String to, {
  required String paymentStatus,
}) =>
    switch ((from, to)) {
      ('Pending', 'Viewed') => true,
      ('Pending', 'Shortlisted') => true,
      ('Viewed', 'Shortlisted') => true,
      ('Viewed', 'Rejected') => true,
      ('Viewed', 'Withdrawn') => true,
      ('Pending', 'Rejected') => true,
      ('Pending', 'Withdrawn') => true,
      ('Shortlisted', 'Accepted') => true,
      ('Shortlisted', 'Rejected') => true,
      ('Shortlisted', 'Withdrawn') => true,
      ('Accepted', 'Rejected') =>
        paymentStatus == 'pending' || paymentStatus == 'not_applicable',
      ('Accepted', 'Completed') =>
        paymentStatus == 'funded' ||
        paymentStatus == 'released' ||
        paymentStatus == 'not_applicable',
      _ => false,
    };
