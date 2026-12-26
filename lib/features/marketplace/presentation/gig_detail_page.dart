import 'package:flutter/material.dart';

import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/media.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../data/marketplace_repository.dart';
import '../domain/marketplace_logic.dart';
import 'checkout_page.dart';
import 'marketplace_widgets.dart';

/// Fiverr-style gig detail: gallery, package tabs with feature
/// checklist / delivery / revisions, Continue + Contact, About,
/// FAQ accordion, seller card and real reviews with subscores.
class MarketplaceGigDetailPage extends StatefulWidget {
  const MarketplaceGigDetailPage({super.key});
  @override
  State<MarketplaceGigDetailPage> createState() =>
      _MarketplaceGigDetailPageState();
}

class _MarketplaceGigDetailPageState extends State<MarketplaceGigDetailPage> {
  final _repo = MarketplaceRepository();
  final _galleryController = PageController();
  int _galleryIndex = 0;
  String _selectedPackage = 'Standard';

  @override
  void dispose() {
    _galleryController.dispose();
    super.dispose();
  }

  Future<void> _contactSeller(MarketplaceGig gig) async {
    final store = TalaashScope.of(context);
    final seller = memberFor(store, gig.sellerId);
    if (seller == null) {
      toast(
        context,
        'Seller profile is still loading. Please try again in a moment.',
      );
      return;
    }
    final opened = await TalaashScope.messages(context).startChatWith(seller);
    if (!mounted) return;
    if (opened) {
      Nav.go(context, 'chat_conversation');
    } else {
      toast(
        context,
        'Could not start the conversation. Check your connection and try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final gigId = ModalRoute.of(context)?.settings.arguments as String? ?? '';
    final store = TalaashScope.of(context);
    return StreamBuilder<MarketplaceGig?>(
      stream: _repo.watchGig(gigId),
      builder: (context, snap) {
        if (snap.hasError) {
          return TPage(
            title: 'Gig unavailable',
            tag: 'MARKETPLACE / GIG',
            children: [marketplaceStreamError(snap.error)],
          );
        }
        if (!snap.hasData) {
          return const TPage(
            title: 'Loading gig',
            tag: 'MARKETPLACE / GIG',
            children: [SkeletonList(count: 2)],
          );
        }
        final gig = snap.data;
        if (gig == null) {
          return const TPage(
            title: 'Gig unavailable',
            subtitle: 'This gig may have been removed by the seller.',
            tag: 'MARKETPLACE / GIG',
            children: [],
          );
        }
        final isMine = gig.sellerId == store.uid;
        final seller = memberFor(store, gig.sellerId);
        final package = gig.packageByName(_selectedPackage);
        return TPage(
          title: gig.title,
          subtitle: 'Offered by ${gig.sellerName}',
          tag: 'MARKETPLACE / GIG',
          children: [
            // Gallery
            if (gig.galleryUrls.isEmpty)
              NetworkCover(category: gig.category, height: 220)
            else ...[
              SizedBox(
                height: 260,
                child: PageView.builder(
                  controller: _galleryController,
                  itemCount: gig.galleryUrls.length,
                  onPageChanged: (i) => setState(() => _galleryIndex = i),
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: NetworkCover(
                      category: gig.category,
                      height: 260,
                      imageUrl: gig.galleryUrls[i],
                    ),
                  ),
                ),
              ),
              if (gig.galleryUrls.length > 1) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < gig.galleryUrls.length; i++)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == _galleryIndex ? Pal.olive : Pal.line,
                        ),
                      ),
                  ],
                ),
              ],
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 7,
              runSpacing: 6,
              children: [
                tag(gig.category),
                if (gig.subcategory.isNotEmpty) tag(gig.subcategory),
                for (final t in gig.tags) tag(t),
              ],
            ),
            const SizedBox(height: 16),

            // Package tabs
            sectionHeader('Choose a package'),
            TCard(
              padding: 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      for (final p in gig.packages)
                        Expanded(
                          child: InkWell(
                            onTap: () =>
                                setState(() => _selectedPackage = p.name),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                color: _selectedPackage == p.name
                                    ? Pal.lilac
                                    : Colors.transparent,
                                border: Border(
                                  bottom: BorderSide(
                                    color: _selectedPackage == p.name
                                        ? Pal.olive
                                        : Pal.line,
                                    width: _selectedPackage == p.name ? 3 : 1,
                                  ),
                                ),
                              ),
                              child: Text(
                                p.name,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: _selectedPackage == p.name
                                      ? Pal.tealDeep
                                      : Pal.muted,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: tTitle(
                                '${package.name} package',
                                size: 19,
                              ),
                            ),
                            tTitle(formatPkr(package.price), size: 20),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 16,
                          runSpacing: 6,
                          children: [
                            _fact(
                              Icons.schedule_outlined,
                              '${package.deliveryDays} day${package.deliveryDays == 1 ? '' : 's'} delivery',
                            ),
                            _fact(
                              Icons.replay_rounded,
                              '${package.revisions} revision${package.revisions == 1 ? '' : 's'}',
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        for (final feature in package.features)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 7),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: Pal.olive,
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: Text(feature)),
                              ],
                            ),
                          ),
                        if (gig.extras.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          secondary(
                            '${gig.extras.length} gig extra${gig.extras.length == 1 ? '' : 's'} available at checkout.',
                          ),
                        ],
                        const SizedBox(height: 14),
                        if (isMine)
                          secondary(
                            'This is your gig. Manage it from your seller dashboard.',
                          )
                        else if (!gig.isActive)
                          secondary(
                            'This gig is paused by the seller and cannot be ordered right now.',
                          )
                        else ...[
                          SizedBox(
                            width: double.infinity,
                            child: TButton(
                              'Continue (${formatPkr(package.price)})',
                              icon: Icons.arrow_forward_rounded,
                              onTap: () {
                                if (!store.canInteract) {
                                  toast(context, store.verificationBanner);
                                  return;
                                }
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => MarketplaceCheckoutPage(
                                      gig: gig,
                                      package: package,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: TButton(
                              'Contact seller',
                              outline: true,
                              icon: Icons.chat_bubble_outline_rounded,
                              onTap: () => _contactSeller(gig),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // About
            sectionHeader('About this gig'),
            TCard(child: secondary(gig.description)),

            // FAQs
            if (gig.faqs.isNotEmpty) ...[
              sectionHeader('Frequently asked questions'),
              TCard(
                padding: 6,
                child: Column(
                  children: [
                    for (final faq in gig.faqs)
                      ExpansionTile(
                        title: Text(
                          faq.question,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          14,
                        ),
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        children: [secondary(faq.answer)],
                      ),
                  ],
                ),
              ),
            ],

            // Seller card
            sectionHeader('About the seller'),
            TCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      clickableAvatar(
                        context,
                        gig.sellerName,
                        radius: 28,
                        photoUrl: seller?.photoUrl,
                        uid: gig.sellerId,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    gig.sellerName,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                if (seller?.verified ?? false) ...[
                                  const SizedBox(width: 5),
                                  verifiedTick(),
                                ],
                              ],
                            ),
                            if (seller != null)
                              secondary(
                                [
                                  if (seller.headline.isNotEmpty)
                                    seller.headline
                                  else if (seller.skill.isNotEmpty)
                                    seller.skill,
                                  seller.sellerLevel.label,
                                  if (seller.premium) 'Premium',
                                ].join(' · '),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (seller != null) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 18,
                      runSpacing: 8,
                      children: [
                        if (seller.university.isNotEmpty)
                          _fact(Icons.school_outlined, seller.university),
                        if (seller.location.isNotEmpty)
                          _fact(Icons.place_outlined, seller.location),
                        if (seller.accountCreatedAt != null)
                          _fact(
                            Icons.calendar_month_outlined,
                            'Member since ${seller.accountCreatedAt!.year}',
                          ),
                        if (seller.completedOrders > 0)
                          _fact(
                            Icons.task_alt_rounded,
                            '${seller.completedOrders} completed orders',
                          ),
                      ],
                    ),
                    if (seller.about.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      secondary(seller.about),
                    ],
                  ],
                  const SizedBox(height: 12),
                  StreamBuilder<List<OrderReview>>(
                    stream: _repo.watchSellerReviews(gig.sellerId),
                    builder: (context, reviewSnap) {
                      final aggregate = aggregateReviews(
                        reviewSnap.data ?? const [],
                      );
                      return Row(
                        children: [
                          ratingLine(aggregate, size: 15),
                          if (aggregate.hasReviews)
                            secondary('  seller rating'),
                        ],
                      );
                    },
                  ),
                  if (!isMine) ...[
                    const SizedBox(height: 14),
                    TButton(
                      'Contact seller',
                      outline: true,
                      icon: Icons.chat_bubble_outline_rounded,
                      onTap: () => _contactSeller(gig),
                    ),
                  ],
                ],
              ),
            ),

            // Reviews for this gig
            sectionHeader('Reviews'),
            StreamBuilder<List<OrderReview>>(
              stream: _repo.watchGigReviews(gig.id),
              builder: (context, reviewSnap) {
                if (reviewSnap.hasError) {
                  return marketplaceStreamError(reviewSnap.error);
                }
                if (!reviewSnap.hasData) return const SkeletonList(count: 1);
                final reviews = reviewSnap.data!;
                final aggregate = aggregateReviews(reviews);
                if (!aggregate.hasReviews) {
                  return TCard(
                    child: secondary(
                      'No reviews yet. Reviews appear here after buyers '
                      'complete real orders for this gig.',
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ratingStars(aggregate.average, size: 20),
                              const SizedBox(width: 8),
                              tTitle(
                                '${aggregate.average.toStringAsFixed(1)} (${aggregate.count})',
                                size: 18,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _subscore(
                            'Seller communication',
                            aggregate.communicationAverage,
                          ),
                          _subscore(
                            'Service as described',
                            aggregate.serviceAverage,
                          ),
                          _subscore(
                            'Recommend to a friend',
                            aggregate.recommendAverage,
                          ),
                          const SizedBox(height: 10),
                          for (var star = 5; star >= 1; star--)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 52,
                                    child: Text('$star stars'),
                                  ),
                                  Expanded(
                                    child: LinearProgressIndicator(
                                      value: aggregate.count == 0
                                          ? 0
                                          : (aggregate.distribution[star] ??
                                                    0) /
                                                aggregate.count,
                                      minHeight: 8,
                                      borderRadius: BorderRadius.circular(6),
                                      color: const Color(0xFFE3A008),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text('${aggregate.distribution[star] ?? 0}'),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    for (final review in reviews)
                      TCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                avatar(
                                  review.reviewerName.isEmpty
                                      ? 'Buyer'
                                      : review.reviewerName,
                                  radius: 16,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    review.reviewerName.isEmpty
                                        ? 'Buyer'
                                        : review.reviewerName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                ratingStars(review.rating.toDouble(), size: 15),
                              ],
                            ),
                            const SizedBox(height: 8),
                            secondary(review.text),
                            if (review.communication > 0) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 14,
                                runSpacing: 4,
                                children: [
                                  _fact(
                                    Icons.forum_outlined,
                                    'Communication ${review.communication}/5',
                                  ),
                                  _fact(
                                    Icons.description_outlined,
                                    'As described ${review.serviceAsDescribed}/5',
                                  ),
                                  _fact(
                                    Icons.thumb_up_outlined,
                                    'Recommend ${review.recommend}/5',
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _fact(IconData icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: Pal.tealDeep),
      const SizedBox(width: 6),
      Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
    ],
  );

  Widget _subscore(String label, double average) {
    if (average <= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          ratingStars(average, size: 15),
          const SizedBox(width: 8),
          Text(
            average.toStringAsFixed(1),
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
