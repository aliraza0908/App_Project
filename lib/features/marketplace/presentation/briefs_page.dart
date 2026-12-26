import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../data/marketplace_repository.dart';
import '../domain/marketplace_logic.dart';
import 'marketplace_widgets.dart';

/// Buyer briefs (Fiverr "post a request"): buyers describe what they
/// need with a budget; sellers send offers; accepting an offer
/// creates a real escrow order.
class MarketplaceBriefsPage extends StatefulWidget {
  const MarketplaceBriefsPage({super.key});
  @override
  State<MarketplaceBriefsPage> createState() => _MarketplaceBriefsPageState();
}

class _MarketplaceBriefsPageState extends State<MarketplaceBriefsPage> {
  final _repo = MarketplaceRepository();
  int _tab = 0; // 0 open briefs, 1 my briefs

  Future<void> _postBrief() async {
    final store = TalaashScope.of(context);
    final title = TextEditingController();
    final description = TextEditingController();
    final budgetMin = TextEditingController();
    final budgetMax = TextEditingController();
    final days = TextEditingController(text: '7');
    var category = marketplaceCategories.first;
    String? error;
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Post a buyer brief'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: title,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'What do you need?',
                    hintText: 'I need a logo and brand kit for my startup',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    for (final c in marketplaceCategories)
                      DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (v) =>
                      setDialogState(() => category = v ?? category),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: description,
                  maxLines: 5,
                  maxLength: 3000,
                  decoration: const InputDecoration(
                    labelText: 'Describe the work',
                    hintText:
                        'Details, must-haves, examples you like, deadline…',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: budgetMin,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Budget from (PKR)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: budgetMax,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Budget to (PKR)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: days,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Delivery time (days)',
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(error!, style: const TextStyle(color: Colors.redAccent)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final validation = validateBrief(
                  title: title.text,
                  description: description.text,
                  category: category,
                  budgetMin: int.tryParse(budgetMin.text.trim()) ?? 0,
                  budgetMax: int.tryParse(budgetMax.text.trim()) ?? 0,
                  deliveryDays: int.tryParse(days.text.trim()) ?? 0,
                );
                if (validation != null) {
                  setDialogState(() => error = validation);
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Post brief'),
            ),
          ],
        ),
      ),
    );
    if (submitted != true || !mounted) return;
    try {
      await _repo.createBrief(
        buyerName: store.name,
        title: title.text,
        description: description.text,
        category: category,
        budgetMin: int.parse(budgetMin.text.trim()),
        budgetMax: int.parse(budgetMax.text.trim()),
        deliveryDays: int.parse(days.text.trim()),
      );
      if (mounted) {
        setState(() => _tab = 1);
        toast(context, 'Brief posted. Sellers can now send offers.');
      }
    } on MarketplaceException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _sendOffer(BuyerBrief brief) async {
    final store = TalaashScope.of(context);
    final message = TextEditingController();
    final price = TextEditingController();
    final days = TextEditingController(text: '${brief.deliveryDays}');
    final revisions = TextEditingController(text: '1');
    String? error;
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Send an offer'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  brief.title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                secondary(
                  'Budget ${formatPkr(brief.budgetMin)} – ${formatPkr(brief.budgetMax)}',
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: message,
                  maxLines: 5,
                  maxLength: 1500,
                  decoration: const InputDecoration(
                    labelText: 'Your offer',
                    hintText:
                        'How you will do the work, what is included, your experience…',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: price,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Price (PKR)'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: days,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Delivery (days)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: revisions,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Revisions',
                        ),
                      ),
                    ),
                  ],
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(error!, style: const TextStyle(color: Colors.redAccent)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final validation = validateOffer(
                  message: message.text,
                  price: int.tryParse(price.text.trim()) ?? 0,
                  deliveryDays: int.tryParse(days.text.trim()) ?? 0,
                  revisions: int.tryParse(revisions.text.trim()) ?? -1,
                  sellerId: store.uid ?? '',
                  briefBuyerId: brief.buyerId,
                );
                if (validation != null) {
                  setDialogState(() => error = validation);
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Send offer'),
            ),
          ],
        ),
      ),
    );
    if (submitted != true || !mounted) return;
    try {
      await _repo.createOffer(
        brief,
        sellerName: store.name,
        message: message.text,
        price: int.parse(price.text.trim()),
        deliveryDays: int.parse(days.text.trim()),
        revisions: int.parse(revisions.text.trim()),
      );
      if (mounted) toast(context, 'Offer sent to ${brief.buyerName}.');
    } on MarketplaceException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  Future<void> _acceptOffer(BuyerBrief brief, BriefOffer offer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Accept this offer?'),
        content: Text(
          'An order of ${formatPkr(offer.price)} will be created with '
          '${offer.sellerName}. You will fund escrow by JazzCash/Easypaisa '
          'before work starts.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Accept offer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final orderId = await _repo.acceptOffer(brief, offer);
      if (!mounted) return;
      toast(context, 'Offer accepted. Fund escrow to start the work.');
      Nav.open(context, 'marketplace_order', orderId);
    } on MarketplaceException catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = TalaashScope.of(context);
    final uid = store.uid ?? '';
    return TPage(
      title: 'Buyer briefs',
      subtitle:
          'Post what you need and receive seller offers, or send offers on open briefs.',
      tag: 'MARKETPLACE / BRIEFS',
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: () {
                if (!store.canInteract) {
                  toast(context, store.verificationBanner);
                  return;
                }
                _postBrief();
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Post a brief'),
            ),
            ChoiceChip(
              label: const Text('Open briefs'),
              selected: _tab == 0,
              onSelected: (_) => setState(() => _tab = 0),
            ),
            ChoiceChip(
              label: const Text('My briefs'),
              selected: _tab == 1,
              onSelected: (_) => setState(() => _tab = 1),
            ),
          ],
        ),
        const SizedBox(height: 16),
        StreamBuilder<List<BuyerBrief>>(
          stream: _tab == 0
              ? _repo.watchOpenBriefs()
              : _repo.watchMyBriefs(uid),
          builder: (context, snap) {
            if (snap.hasError) return marketplaceStreamError(snap.error);
            if (!snap.hasData) return const SkeletonList();
            var briefs = snap.data!;
            if (_tab == 0) {
              // My own briefs live under My briefs; sellers browse others'.
              briefs = briefs.where((b) => b.buyerId != uid).toList();
            }
            if (briefs.isEmpty) {
              return EmptyState(
                icon: Icons.assignment_outlined,
                title: _tab == 0 ? 'No open briefs' : 'No briefs yet',
                message: _tab == 0
                    ? 'When buyers post requests, they will appear here for your offers.'
                    : 'Post a brief describing what you need and sellers will send offers.',
                ctaLabel: 'Post a brief',
                onCta: _postBrief,
              );
            }
            return Column(
              children: [
                for (final brief in briefs) _briefCard(context, brief, uid),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _briefCard(BuildContext context, BuyerBrief brief, String uid) {
    final mine = brief.buyerId == uid;
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              tag(brief.category),
              const SizedBox(width: 8),
              tag(switch (brief.status) {
                BriefStatus.open => 'Open',
                BriefStatus.awarded => 'Awarded',
                _ => 'Closed',
              }),
              const Spacer(),
              Text(
                '${formatPkr(brief.budgetMin)} – ${formatPkr(brief.budgetMax)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: Pal.tealDeep,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          tTitle(brief.title, size: 17),
          const SizedBox(height: 6),
          secondary(brief.description),
          const SizedBox(height: 8),
          secondary(
            'Buyer: ${brief.buyerName} · Delivery in ${brief.deliveryDays} day${brief.deliveryDays == 1 ? '' : 's'}',
          ),
          const SizedBox(height: 12),
          StreamBuilder<List<BriefOffer>>(
            stream: _repo.watchOffers(brief.id),
            builder: (context, snap) {
              final offers = snap.data ?? const <BriefOffer>[];
              final pending = offers
                  .where((o) => o.status == OfferStatus.pending)
                  .length;
              final myOffer = offers
                  .where((o) => o.sellerId == uid)
                  .firstOrNull;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  secondary(
                    offers.isEmpty
                        ? 'No offers yet'
                        : '${offers.length} offer${offers.length == 1 ? '' : 's'}'
                              '${pending > 0 ? ' · $pending pending' : ''}',
                  ),
                  if (mine && offers.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    for (final offer in offers) _offerRow(brief, offer, mine),
                  ],
                  if (!mine && myOffer != null) ...[
                    const SizedBox(height: 12),
                    _offerRow(brief, myOffer, mine),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (!mine &&
                          brief.status == BriefStatus.open &&
                          (myOffer == null ||
                              myOffer.status != OfferStatus.pending))
                        FilledButton.icon(
                          onPressed: () => _sendOffer(brief),
                          icon: const Icon(Icons.send_outlined, size: 17),
                          label: const Text('Send offer'),
                        ),
                      if (mine && brief.status == BriefStatus.open)
                        OutlinedButton(
                          onPressed: () async {
                            try {
                              await _repo.closeBrief(brief);
                              if (context.mounted) {
                                toast(context, 'Brief closed');
                              }
                            } on MarketplaceException catch (e) {
                              if (context.mounted) toast(context, e.message);
                            }
                          },
                          child: const Text('Close brief'),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _offerRow(BuyerBrief brief, BriefOffer offer, bool asBuyer) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Pal.lilac.withValues(alpha: .55),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  offer.sellerName,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              tag(switch (offer.status) {
                OfferStatus.pending => 'Pending',
                OfferStatus.accepted => 'Accepted',
                OfferStatus.declined => 'Declined',
                _ => 'Withdrawn',
              }),
            ],
          ),
          const SizedBox(height: 6),
          secondary(offer.message),
          const SizedBox(height: 8),
          Text(
            '${formatPkr(offer.price)} · ${offer.deliveryDays} day${offer.deliveryDays == 1 ? '' : 's'} · '
            '${offer.revisions} revision${offer.revisions == 1 ? '' : 's'}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          if (offer.status == OfferStatus.pending) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                if (asBuyer) ...[
                  FilledButton(
                    onPressed: () => _acceptOffer(brief, offer),
                    child: const Text('Accept offer'),
                  ),
                  OutlinedButton(
                    onPressed: () async {
                      try {
                        await _repo.declineOffer(brief, offer);
                        if (mounted) toast(context, 'Offer declined');
                      } on MarketplaceException catch (e) {
                        if (mounted) toast(context, e.message);
                      }
                    },
                    child: const Text('Decline'),
                  ),
                ] else
                  OutlinedButton(
                    onPressed: () async {
                      try {
                        await _repo.withdrawOffer(brief, offer);
                        if (mounted) toast(context, 'Offer withdrawn');
                      } on MarketplaceException catch (e) {
                        if (mounted) toast(context, e.message);
                      }
                    },
                    child: const Text('Withdraw offer'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
