import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../payments/domain/manual_payment.dart';
import '../domain/marketplace_logic.dart';

/// Error with a message that is safe to show to the user.
class MarketplaceException implements Exception {
  const MarketplaceException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Firestore access for the Fiverr-style marketplace.
///
/// Collections (all rules in firestore.rules):
/// - `gigs/{gigId}` public listing + `users/{uid}/gigs/{gigId}` own copy
/// - `orders/{orderId}` buyer/seller/admin only
/// - `reviews/{orderId}_{buyerId}` one review per completed order
/// - `briefs/{briefId}` buyer requests, `briefs/{briefId}/offers/{id}`
/// - `paymentTids/{tid}` create-only TID registry (shared with the
///   application escrow flow, so a TID can never fund two things)
class MarketplaceRepository {
  MarketplaceRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _dbOverride = firestore,
      _authOverride = auth;
  final FirebaseFirestore? _dbOverride;
  final FirebaseAuth? _authOverride;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  static const _timeout = Duration(seconds: 15);

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const MarketplaceException(
        'Your session has ended. Please sign in again.',
      );
    }
    return uid;
  }

  CollectionReference<Map<String, dynamic>> get _gigs => _db.collection('gigs');
  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection('orders');
  CollectionReference<Map<String, dynamic>> get _briefs =>
      _db.collection('briefs');

  // -------------------------------------------------------------------
  // Gigs
  // -------------------------------------------------------------------

  /// Public marketplace listing (active gigs, newest first).
  Stream<List<MarketplaceGig>> watchGigs() =>
      _gigs.limit(100).snapshots().map((snap) {
        final gigs =
            snap.docs
                .map((d) => MarketplaceGig.fromMap(d.id, d.data()))
                .where((g) => g.isActive)
                .toList()
              ..sort(
                (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
                  a.createdAt ?? DateTime(0),
                ),
              );
        return gigs;
      });

  Stream<List<MarketplaceGig>> watchMyGigs(String uid) =>
      _gigs.where('ownerId', isEqualTo: uid).limit(100).snapshots().map((snap) {
        final gigs =
            snap.docs
                .map((d) => MarketplaceGig.fromMap(d.id, d.data()))
                .toList()
              ..sort(
                (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
                  a.createdAt ?? DateTime(0),
                ),
              );
        return gigs;
      });

  Stream<MarketplaceGig?> watchGig(String gigId) => _gigs
      .doc(gigId)
      .snapshots()
      .map(
        (doc) =>
            doc.exists ? MarketplaceGig.fromMap(doc.id, doc.data()!) : null,
      );

  /// Publishes a gig from the create-gig wizard: the seller's own copy
  /// at users/{uid}/gigs/{id} plus the public mirror at gigs/{id},
  /// written in one batch so discovery never sees a half-written gig.
  Future<String> createGig({
    required String sellerName,
    required String contactEmail,
    required String title,
    required String category,
    required String subcategory,
    required List<String> tags,
    required String description,
    required List<GigPackage> packages,
    required List<GigExtra> extras,
    required List<GigFaq> faqs,
    required List<GigRequirement> requirements,
    required List<String> gallery,
    bool isActive = true,
  }) => _guard(() async {
    final error = validateGigDraft(
      title: title,
      category: category,
      subcategory: subcategory,
      tags: tags,
      description: description,
      packages: packages,
      extras: extras,
      faqs: faqs,
      requirements: requirements,
    );
    if (error != null) throw MarketplaceException(error);
    final uid = _uid;
    final myGigs = _db.collection('users').doc(uid).collection('gigs');
    final duplicate = await myGigs
        .where('titleLower', isEqualTo: title.trim().toLowerCase())
        .limit(1)
        .get(const GetOptions(source: Source.server))
        .timeout(_timeout);
    if (duplicate.docs.isNotEmpty) {
      throw const MarketplaceException(
        'You already have a gig with this title. Please choose another title.',
      );
    }
    final basic = packages.first;
    final shared = <String, dynamic>{
      'title': title.trim(),
      'category': category,
      'subcategory': subcategory,
      'tags': normalizeTags(tags),
      'price': basic.price,
      'deliveryDays': basic.deliveryDays,
      'description': description.trim(),
      'isActive': isActive,
      'imageUrl': gallery.isEmpty ? '' : gallery.first,
      'gallery': gallery.take(6).toList(),
      'packages': packages.map((p) => p.toMap()).toList(),
      'extras': extras.map((e) => e.toMap()).toList(),
      'faqs': faqs.map((f) => f.toMap()).toList(),
      'requirements': requirements.map((r) => r.toMap()).toList(),
    };
    final ref = myGigs.doc();
    final batch = _db.batch();
    batch.set(ref, {
      ...shared,
      'titleLower': title.trim().toLowerCase(),
      'contactEmail': contactEmail.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(_gigs.doc(ref.id), {
      ...shared,
      'ownerId': uid,
      'ownerName': sellerName,
      'views': 0,
      'savesCount': 0,
      'applicationsCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit().timeout(_timeout);
    return ref.id;
  });

  /// Pauses / reactivates one of my gigs (both copies).
  Future<void> setGigActive(String gigId, bool isActive) => _guard(() async {
    final uid = _uid;
    final batch = _db.batch();
    batch.update(
      _db.collection('users').doc(uid).collection('gigs').doc(gigId),
      {'isActive': isActive, 'updatedAt': FieldValue.serverTimestamp()},
    );
    batch.update(_gigs.doc(gigId), {
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit().timeout(_timeout);
  });

  // -------------------------------------------------------------------
  // Saved gigs (heart) — same users/{uid}/saved docs as the rest of
  // the app, so Saved Items and the marketplace agree.
  // -------------------------------------------------------------------

  Stream<Set<String>> watchSavedGigIds(String uid) => _db
      .collection('users')
      .doc(uid)
      .collection('saved')
      .snapshots()
      .map(
        (snap) => snap.docs
            .map((d) => d.data())
            .where((m) => m['type'] == 'gig')
            .map((m) => (m['targetId'] ?? '').toString())
            .where((id) => id.isNotEmpty)
            .toSet(),
      );

  Future<void> setGigSaved(MarketplaceGig gig, bool saved) => _guard(() async {
    final uid = _uid;
    final ref = _db
        .collection('users')
        .doc(uid)
        .collection('saved')
        .doc('gig_${gig.id}');
    if (saved) {
      await ref
          .set({
            'type': 'gig',
            'targetId': gig.id,
            'createdAt': FieldValue.serverTimestamp(),
          })
          .timeout(_timeout);
    } else {
      await ref.delete().timeout(_timeout);
    }
    // Real saves counter; rules only let non-owners move it by 1.
    if (gig.sellerId != uid) {
      try {
        await _gigs
            .doc(gig.id)
            .update({
              'savesCount': FieldValue.increment(saved ? 1 : -1),
              'updatedAt': FieldValue.serverTimestamp(),
            })
            .timeout(_timeout);
      } catch (_) {
        // The save itself succeeded; a counter miss must not
        // report the whole action as failed.
      }
    }
  });

  // -------------------------------------------------------------------
  // Reviews (real documents only)
  // -------------------------------------------------------------------

  /// All recent reviews, for per-gig aggregates on marketplace cards.
  Stream<List<OrderReview>> watchReviews() => _db
      .collection('reviews')
      .limit(300)
      .snapshots()
      .map(
        (snap) =>
            snap.docs.map((d) => OrderReview.fromMap(d.id, d.data())).toList(),
      );

  Stream<List<OrderReview>> watchGigReviews(String gigId) => _db
      .collection('reviews')
      .where('gigId', isEqualTo: gigId)
      .limit(100)
      .snapshots()
      .map((snap) => _sortedReviews(snap.docs));

  Stream<List<OrderReview>> watchSellerReviews(String sellerId) => _db
      .collection('reviews')
      .where('revieweeId', isEqualTo: sellerId)
      .limit(200)
      .snapshots()
      .map((snap) => _sortedReviews(snap.docs));

  List<OrderReview> _sortedReviews(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final reviews =
        docs.map((d) => OrderReview.fromMap(d.id, d.data())).toList()..sort(
          (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
            a.createdAt ?? DateTime(0),
          ),
        );
    return reviews;
  }

  /// One review per order, from the buyer, after completion. The
  /// deterministic doc id plus firestore.rules enforce both.
  Future<void> submitOrderReview(
    MarketplaceOrder order, {
    required String reviewerName,
    required int rating,
    required int communication,
    required int serviceAsDescribed,
    required int recommend,
    required String text,
  }) => _guard(() async {
    final uid = _uid;
    if (order.buyerId != uid) {
      throw const MarketplaceException('Only the buyer can review this order.');
    }
    if (order.status != OrderStatus.completed) {
      throw const MarketplaceException(
        'Reviews open after the order is completed.',
      );
    }
    final error = validateOrderReview(
      rating: rating,
      communication: communication,
      serviceAsDescribed: serviceAsDescribed,
      recommend: recommend,
      text: text,
    );
    if (error != null) throw MarketplaceException(error);
    await _db
        .collection('reviews')
        .doc('${order.id}_$uid')
        .set({
          'orderId': order.id,
          'gigId': order.gigId,
          'reviewerId': uid,
          'reviewerName': reviewerName,
          'revieweeId': order.sellerId,
          'rating': rating,
          'communication': communication,
          'serviceAsDescribed': serviceAsDescribed,
          'recommend': recommend,
          'text': text.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        })
        .timeout(_timeout);
    await _notify(
      order.sellerId,
      '$reviewerName left you a $rating-star review',
      route: '/marketplace_seller',
    );
  });

  // -------------------------------------------------------------------
  // Orders
  // -------------------------------------------------------------------

  Future<String> createOrder({
    required MarketplaceGig gig,
    required GigPackage package,
    required List<GigExtra> extras,
    required Map<String, String> requirementAnswers,
    required String buyerName,
  }) => _guard(() async {
    final uid = _uid;
    final total = orderTotal(package, extras);
    final error = validateNewOrder(
      buyerId: uid,
      sellerId: gig.sellerId,
      total: total,
    );
    if (error != null) throw MarketplaceException(error);
    final answerError = validateRequirementAnswers(
      gig.requirements,
      requirementAnswers,
    );
    if (answerError != null) throw MarketplaceException(answerError);
    final ref = await _orders
        .add({
          'gigId': gig.id,
          'gigTitle': gig.title,
          'buyerId': uid,
          'buyerName': buyerName,
          'sellerId': gig.sellerId,
          'sellerName': gig.sellerName,
          'packageName': package.name,
          'packagePrice': package.price,
          'extras': extras.map((e) => e.toMap()).toList(),
          'total': total,
          'packageDeliveryDays': package.deliveryDays,
          'deliveryDays': orderDeliveryDays(package, extras),
          'revisionsAllowed': package.revisions,
          'revisionsUsed': 0,
          'status': OrderStatus.pendingPayment,
          'paymentStatus': OrderPaymentStatus.pending,
          'requirementAnswers': requirementAnswers,
          'paymentMethod': '',
          'payerNumber': '',
          'tid': '',
          'screenshotUrl': '',
          'deliveryMessage': '',
          'deliveryAttachmentUrl': '',
          'revisionNote': '',
          'disputeReason': '',
          'resolutionNote': '',
          'briefId': '',
          'offerId': '',
          'timeline': [_event(OrderStatus.pendingPayment, 'Order placed', uid)],
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(_timeout);
    await _notify(
      gig.sellerId,
      '$buyerName placed an order for ${gig.title}',
      route: '/marketplace_orders',
    );
    return ref.id;
  });

  Stream<MarketplaceOrder?> watchOrder(String orderId) => _orders
      .doc(orderId)
      .snapshots()
      .map(
        (doc) =>
            doc.exists ? MarketplaceOrder.fromMap(doc.id, doc.data()!) : null,
      );

  Stream<List<MarketplaceOrder>> watchBuyingOrders(String uid) => _orders
      .where('buyerId', isEqualTo: uid)
      .limit(100)
      .snapshots()
      .map((snap) => _sortedOrders(snap.docs));

  Stream<List<MarketplaceOrder>> watchSellingOrders(String uid) => _orders
      .where('sellerId', isEqualTo: uid)
      .limit(100)
      .snapshots()
      .map((snap) => _sortedOrders(snap.docs));

  /// Admin queue: orders whose manual payment awaits verification,
  /// plus disputed orders that need a decision.
  Stream<List<MarketplaceOrder>> watchAdminOrderQueue() => _orders
      .where(
        'status',
        whereIn: [OrderStatus.pendingVerification, OrderStatus.disputed],
      )
      .limit(100)
      .snapshots()
      .map((snap) => _sortedOrders(snap.docs));

  List<MarketplaceOrder> _sortedOrders(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final orders =
        docs.map((d) => MarketplaceOrder.fromMap(d.id, d.data())).toList()
          ..sort(
            (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
              a.createdAt ?? DateTime(0),
            ),
          );
    return orders;
  }

  Map<String, dynamic> _event(String status, String note, String actorId) => {
    'status': status,
    'at': DateTime.now().millisecondsSinceEpoch,
    'note': note,
    'actorId': actorId,
  };

  /// Buyer submits the JazzCash/Easypaisa TID for escrow funding.
  /// The TID is claimed in the shared paymentTids registry first, so
  /// the same receipt can never fund two orders/applications.
  Future<void> submitPayment(
    MarketplaceOrder order, {
    required String paymentMethod,
    required String tid,
    required String payerNumber,
    String screenshotUrl = '',
  }) => _guard(() async {
    final uid = _uid;
    if (order.buyerId != uid) {
      throw const MarketplaceException(
        'Only the buyer can pay for this order.',
      );
    }
    if (!canTransitionOrder(
      order.status,
      OrderStatus.pendingVerification,
      OrderActor.buyer,
    )) {
      throw MarketplaceException(
        'Payment cannot be submitted while the order is ${orderStatusLabel(order.status).toLowerCase()}.',
      );
    }
    if (!manualPaymentMethods.containsKey(paymentMethod)) {
      throw const MarketplaceException('Please choose JazzCash or Easypaisa.');
    }
    if (!isValidTid(tid)) {
      throw const MarketplaceException(
        'Please enter a valid Transaction ID (TID) from your JazzCash/Easypaisa receipt.',
      );
    }
    final cleanNumber = normalizePkMobileNumber(payerNumber);
    if (cleanNumber == null) {
      throw const MarketplaceException(
        'Enter the JazzCash/Easypaisa number you paid from (03XX-XXXXXXX).',
      );
    }
    final cleanTid = tid.trim();
    final claimRef = _db.collection('paymentTids').doc(cleanTid);
    try {
      await claimRef
          .set({
            'uid': uid,
            'orderId': order.id,
            'createdAt': FieldValue.serverTimestamp(),
          })
          .timeout(_timeout);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const MarketplaceException(
          'This Transaction ID (TID) was already used. Enter the TID from this payment only.',
        );
      }
      rethrow;
    }
    try {
      await _orders
          .doc(order.id)
          .update({
            'status': OrderStatus.pendingVerification,
            'paymentStatus': OrderPaymentStatus.pendingVerification,
            'paymentMethod': paymentMethod,
            'payerNumber': cleanNumber,
            'tid': cleanTid,
            'screenshotUrl': screenshotUrl,
            'timeline': FieldValue.arrayUnion([
              _event(
                OrderStatus.pendingVerification,
                'Payment submitted for verification',
                uid,
              ),
            ]),
            'updatedAt': FieldValue.serverTimestamp(),
          })
          .timeout(_timeout);
    } catch (_) {
      // Free the TID so a genuine retry is not blocked.
      try {
        await claimRef.delete();
      } catch (_) {}
      rethrow;
    }
    await _notify(
      order.sellerId,
      'Payment submitted for ${order.gigTitle} — awaiting verification',
      route: '/marketplace_orders',
    );
  });

  /// Admin verified the TID: escrow is funded and the delivery clock
  /// starts now (dueAt = now + deliveryDays).
  Future<void> adminVerifyPayment(MarketplaceOrder order) => _transition(
    order,
    OrderStatus.inProgress,
    OrderActor.admin,
    note: 'Payment verified — escrow funded, work started',
    fields: {
      'paymentStatus': OrderPaymentStatus.funded,
      'startedAt': FieldValue.serverTimestamp(),
      'dueAt': Timestamp.fromDate(
        DateTime.now().add(Duration(days: order.deliveryDays)),
      ),
    },
  );

  /// Admin could not verify the TID: buyer may pay again with a new
  /// receipt. The old TID stays claimed in the registry.
  Future<void> adminRejectPayment(MarketplaceOrder order, String note) =>
      _transition(
        order,
        OrderStatus.pendingPayment,
        OrderActor.admin,
        note: note.trim().isEmpty
            ? 'Payment could not be verified — please pay again'
            : note.trim(),
        fields: {
          'paymentStatus': OrderPaymentStatus.pending,
          'tid': '',
          'payerNumber': '',
          'paymentMethod': '',
          'screenshotUrl': '',
        },
      );

  Future<void> deliverOrder(
    MarketplaceOrder order, {
    required String message,
    String attachmentUrl = '',
  }) => _guard(() async {
    if (message.trim().length < 10) {
      throw const MarketplaceException(
        'Describe what you delivered in at least 10 characters.',
      );
    }
    await _transition(
      order,
      OrderStatus.delivered,
      OrderActor.seller,
      note: 'Seller delivered the work',
      fields: {
        'deliveryMessage': message.trim(),
        'deliveryAttachmentUrl': attachmentUrl,
        'deliveredAt': FieldValue.serverTimestamp(),
      },
    );
  });

  Future<void> requestRevision(
    MarketplaceOrder order,
    String note,
  ) => _guard(() async {
    if (!canRequestRevision(
      status: order.status,
      revisionsUsed: order.revisionsUsed,
      revisionsAllowed: order.revisionsAllowed,
    )) {
      throw const MarketplaceException(
        'No revisions left on this package. You can accept the delivery or open a dispute.',
      );
    }
    if (note.trim().length < 5) {
      throw const MarketplaceException('Tell the seller what needs to change.');
    }
    await _transition(
      order,
      OrderStatus.revisionRequested,
      OrderActor.buyer,
      note: 'Buyer requested a revision',
      fields: {
        'revisionNote': note.trim(),
        'revisionsUsed': FieldValue.increment(1),
      },
    );
  });

  /// Buyer accepts the delivery: order completes. Escrow stays
  /// 'funded' until an admin releases it to the seller's payout
  /// number; earnings count completed orders either way.
  Future<void> acceptDelivery(MarketplaceOrder order) => _transition(
    order,
    OrderStatus.completed,
    OrderActor.buyer,
    note: 'Buyer accepted the delivery',
    fields: {'completedAt': FieldValue.serverTimestamp()},
  );

  /// Auto-complete a delivered order whose buyer stayed silent past
  /// the review window. Callable by either party or an admin; the
  /// eligibility rule itself is checked here and in firestore.rules.
  Future<void> autoCompleteOrder(MarketplaceOrder order) => _guard(() async {
    if (!isAutoCompleteEligible(
      status: order.status,
      paymentStatus: order.paymentStatus,
      deliveredAt: order.deliveredAt,
      now: DateTime.now(),
    )) {
      throw const MarketplaceException(
        'This order is not eligible for auto-completion yet.',
      );
    }
    await _transition(
      order,
      OrderStatus.completed,
      OrderActor.system,
      note:
          'Auto-completed after $autoCompleteAfterDays days without buyer action',
      fields: {'completedAt': FieldValue.serverTimestamp()},
    );
  });

  Future<void> openDispute(MarketplaceOrder order, String reason) =>
      _guard(() async {
        if (reason.trim().length < 10) {
          throw const MarketplaceException(
            'Describe the problem in at least 10 characters.',
          );
        }
        final actor = order.buyerId == _uid
            ? OrderActor.buyer
            : OrderActor.seller;
        await _transition(
          order,
          OrderStatus.disputed,
          actor,
          note: 'Dispute opened',
          fields: {'disputeReason': reason.trim()},
        );
      });

  Future<void> cancelOrder(MarketplaceOrder order) => _guard(() async {
    final actor = order.buyerId == _uid ? OrderActor.buyer : OrderActor.seller;
    await _transition(
      order,
      OrderStatus.cancelled,
      actor,
      note: 'Order cancelled',
      fields: {
        if (order.paymentStatus == OrderPaymentStatus.funded)
          'paymentStatus': OrderPaymentStatus.refunded,
      },
    );
  });

  /// Admin dispute decision: complete (seller paid) or refund (buyer
  /// repaid). Money movement itself is manual, like all escrow here.
  Future<void> adminResolveDispute(
    MarketplaceOrder order, {
    required bool refundBuyer,
    required String note,
  }) => _transition(
    order,
    refundBuyer ? OrderStatus.refunded : OrderStatus.completed,
    OrderActor.admin,
    note: note.trim().isEmpty
        ? (refundBuyer
              ? 'Dispute resolved — refund to buyer'
              : 'Dispute resolved — order completed')
        : note.trim(),
    fields: {
      'resolutionNote': note.trim(),
      'paymentStatus': refundBuyer
          ? OrderPaymentStatus.refunded
          : OrderPaymentStatus.funded,
      if (!refundBuyer) 'completedAt': FieldValue.serverTimestamp(),
    },
  );

  /// Admin marks funded escrow on a completed order as released to
  /// the seller (after the manual JazzCash/Easypaisa transfer).
  Future<void> adminReleasePayment(MarketplaceOrder order) => _guard(() async {
    if (order.status != OrderStatus.completed ||
        order.paymentStatus != OrderPaymentStatus.funded) {
      throw const MarketplaceException(
        'Only funded escrow on a completed order can be released.',
      );
    }
    await _orders
        .doc(order.id)
        .update({
          'paymentStatus': OrderPaymentStatus.released,
          'timeline': FieldValue.arrayUnion([
            _event(OrderStatus.completed, 'Escrow released to seller', _uid),
          ]),
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(_timeout);
    await _notify(
      order.sellerId,
      'Escrow released for ${order.gigTitle}',
      route: '/marketplace_seller',
    );
  });

  Future<void> _transition(
    MarketplaceOrder order,
    String to,
    OrderActor actor, {
    required String note,
    Map<String, dynamic> fields = const {},
  }) => _guard(() async {
    final uid = _uid;
    // Role check against the real parties, not just the claim.
    final roleOk = switch (actor) {
      OrderActor.buyer => order.buyerId == uid,
      OrderActor.seller => order.sellerId == uid,
      OrderActor.admin || OrderActor.system => true,
    };
    if (!roleOk) {
      throw const MarketplaceException(
        'You are not allowed to do that on this order.',
      );
    }
    if (!canTransitionOrder(order.status, to, actor)) {
      throw MarketplaceException(
        'Order cannot move from ${orderStatusLabel(order.status)} to ${orderStatusLabel(to)}.',
      );
    }
    await _orders
        .doc(order.id)
        .update({
          'status': to,
          ...fields,
          'timeline': FieldValue.arrayUnion([_event(to, note, uid)]),
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(_timeout);
    final other = uid == order.buyerId ? order.sellerId : order.buyerId;
    await _notify(
      other,
      '${order.gigTitle}: ${orderStatusLabel(to)}',
      route: '/marketplace_orders',
    );
  });

  // -------------------------------------------------------------------
  // Buyer briefs + offers
  // -------------------------------------------------------------------

  Stream<List<BuyerBrief>> watchOpenBriefs() => _briefs
      .where('status', isEqualTo: BriefStatus.open)
      .limit(100)
      .snapshots()
      .map((snap) => _sortedBriefs(snap.docs));

  Stream<List<BuyerBrief>> watchMyBriefs(String uid) => _briefs
      .where('buyerId', isEqualTo: uid)
      .limit(100)
      .snapshots()
      .map((snap) => _sortedBriefs(snap.docs));

  List<BuyerBrief> _sortedBriefs(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final briefs = docs.map((d) => BuyerBrief.fromMap(d.id, d.data())).toList()
      ..sort(
        (a, b) =>
            (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
      );
    return briefs;
  }

  Future<String> createBrief({
    required String buyerName,
    required String title,
    required String description,
    required String category,
    required int budgetMin,
    required int budgetMax,
    required int deliveryDays,
  }) => _guard(() async {
    final error = validateBrief(
      title: title,
      description: description,
      category: category,
      budgetMin: budgetMin,
      budgetMax: budgetMax,
      deliveryDays: deliveryDays,
    );
    if (error != null) throw MarketplaceException(error);
    final ref = await _briefs
        .add({
          'buyerId': _uid,
          'buyerName': buyerName,
          'title': title.trim(),
          'description': description.trim(),
          'category': category,
          'budgetMin': budgetMin,
          'budgetMax': budgetMax,
          'deliveryDays': deliveryDays,
          'status': BriefStatus.open,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(_timeout);
    return ref.id;
  });

  Future<void> closeBrief(BuyerBrief brief) => _guard(() async {
    if (brief.buyerId != _uid) {
      throw const MarketplaceException('Only the buyer can close this brief.');
    }
    await _briefs
        .doc(brief.id)
        .update({
          'status': BriefStatus.closed,
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(_timeout);
  });

  CollectionReference<Map<String, dynamic>> _offers(String briefId) =>
      _briefs.doc(briefId).collection('offers');

  Stream<List<BriefOffer>> watchOffers(String briefId) =>
      _offers(briefId).limit(100).snapshots().map((snap) {
        final offers =
            snap.docs.map((d) => BriefOffer.fromMap(d.id, d.data())).toList()
              ..sort(
                (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
                  a.createdAt ?? DateTime(0),
                ),
              );
        return offers;
      });

  Future<String> createOffer(
    BuyerBrief brief, {
    required String sellerName,
    required String message,
    required int price,
    required int deliveryDays,
    required int revisions,
    String gigId = '',
  }) => _guard(() async {
    final uid = _uid;
    if (brief.status != BriefStatus.open) {
      throw const MarketplaceException('This brief is no longer open.');
    }
    final error = validateOffer(
      message: message,
      price: price,
      deliveryDays: deliveryDays,
      revisions: revisions,
      sellerId: uid,
      briefBuyerId: brief.buyerId,
    );
    if (error != null) throw MarketplaceException(error);
    // One pending offer per seller per brief (deterministic id).
    final ref = _offers(brief.id).doc(uid);
    final existing = await ref.get().timeout(_timeout);
    if (existing.exists && existing.data()?['status'] == OfferStatus.pending) {
      throw const MarketplaceException(
        'You already sent an offer on this brief.',
      );
    }
    await ref
        .set({
          'briefId': brief.id,
          'sellerId': uid,
          'sellerName': sellerName,
          'gigId': gigId,
          'message': message.trim(),
          'price': price,
          'deliveryDays': deliveryDays,
          'revisions': revisions,
          'status': OfferStatus.pending,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(_timeout);
    await _notify(
      brief.buyerId,
      '$sellerName sent an offer on your brief: ${brief.title}',
      route: '/marketplace_briefs',
    );
    return ref.id;
  });

  Future<void> declineOffer(BuyerBrief brief, BriefOffer offer) =>
      _decideOffer(brief, offer, OfferStatus.declined);

  Future<void> withdrawOffer(BuyerBrief brief, BriefOffer offer) =>
      _decideOffer(brief, offer, OfferStatus.withdrawn);

  Future<void> _decideOffer(BuyerBrief brief, BriefOffer offer, String to) =>
      _guard(() async {
        final uid = _uid;
        if (!canTransitionOffer(
          offer.status,
          to,
          actorIsBuyer: brief.buyerId == uid,
          actorIsSeller: offer.sellerId == uid,
        )) {
          throw const MarketplaceException(
            'This offer can no longer be changed.',
          );
        }
        await _offers(brief.id)
            .doc(offer.id)
            .update({'status': to, 'updatedAt': FieldValue.serverTimestamp()})
            .timeout(_timeout);
      });

  /// Buyer accepts an offer: creates a real order (awaiting escrow
  /// payment), marks the offer accepted and the brief awarded.
  Future<String> acceptOffer(
    BuyerBrief brief,
    BriefOffer offer,
  ) => _guard(() async {
    final uid = _uid;
    if (brief.buyerId != uid) {
      throw const MarketplaceException('Only the buyer can accept an offer.');
    }
    if (!canTransitionOffer(
      offer.status,
      OfferStatus.accepted,
      actorIsBuyer: true,
      actorIsSeller: false,
    )) {
      throw const MarketplaceException('This offer can no longer be accepted.');
    }
    final orderRef = _orders.doc();
    final batch = _db.batch();
    batch.set(orderRef, {
      'gigId': offer.gigId,
      'gigTitle': brief.title,
      'buyerId': uid,
      'buyerName': brief.buyerName,
      'sellerId': offer.sellerId,
      'sellerName': offer.sellerName,
      'packageName': 'Custom offer',
      'packagePrice': offer.price,
      'extras': <Map<String, dynamic>>[],
      'total': offer.price,
      'packageDeliveryDays': offer.deliveryDays,
      'deliveryDays': offer.deliveryDays,
      'revisionsAllowed': offer.revisions,
      'revisionsUsed': 0,
      'status': OrderStatus.pendingPayment,
      'paymentStatus': OrderPaymentStatus.pending,
      'requirementAnswers': <String, String>{},
      'paymentMethod': '',
      'payerNumber': '',
      'tid': '',
      'screenshotUrl': '',
      'deliveryMessage': '',
      'deliveryAttachmentUrl': '',
      'revisionNote': '',
      'disputeReason': '',
      'resolutionNote': '',
      'briefId': brief.id,
      'offerId': offer.id,
      'timeline': [
        _event(
          OrderStatus.pendingPayment,
          'Order created from accepted offer',
          uid,
        ),
      ],
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_offers(brief.id).doc(offer.id), {
      'status': OfferStatus.accepted,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_briefs.doc(brief.id), {
      'status': BriefStatus.awarded,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit().timeout(_timeout);
    await _notify(
      offer.sellerId,
      'Your offer was accepted: ${brief.title}',
      route: '/marketplace_orders',
    );
    return orderRef.id;
  });

  // -------------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------------

  Future<void> _notify(
    String uid,
    String title, {
    required String route,
  }) async {
    final me = _auth.currentUser?.uid;
    if (uid.isEmpty || uid == me) return;
    try {
      await _db.collection('users').doc(uid).collection('notifications').add({
        'title': title.length > 300 ? title.substring(0, 300) : title,
        'route': route,
        'actorId': me,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Notifications are best-effort; the order/gig write already
      // succeeded and must not be reported as failed.
    }
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on MarketplaceException {
      rethrow;
    } on TimeoutException {
      throw const MarketplaceException(
        'The connection is too slow or you are offline. Please check your internet and try again.',
      );
    } on FirebaseException catch (e) {
      throw MarketplaceException(switch (e.code) {
        'unavailable' =>
          'No internet connection. Please check your network and try again.',
        'permission-denied' =>
          'Permission denied. Please sign in again and retry.',
        'unauthenticated' => 'Your session has ended. Please sign in again.',
        'not-found' => 'This item no longer exists.',
        _ => 'Something went wrong. Please try again.',
      });
    }
  }
}
