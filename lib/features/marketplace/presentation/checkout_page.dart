import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../data/marketplace_repository.dart';
import '../domain/marketplace_logic.dart';

/// Order checkout: chosen package, optional gig extras, answers to
/// the seller's buyer requirements, then place the order. Escrow
/// payment (JazzCash/Easypaisa TID) happens on the order page.
class MarketplaceCheckoutPage extends StatefulWidget {
  const MarketplaceCheckoutPage({
    super.key,
    required this.gig,
    required this.package,
  });
  final MarketplaceGig gig;
  final GigPackage package;

  @override
  State<MarketplaceCheckoutPage> createState() =>
      _MarketplaceCheckoutPageState();
}

class _MarketplaceCheckoutPageState extends State<MarketplaceCheckoutPage> {
  final _repo = MarketplaceRepository();
  final Set<String> _selectedExtraIds = {};
  final Map<String, TextEditingController> _answerControllers = {};
  final Map<String, String> _choiceAnswers = {};
  bool _placing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final r in widget.gig.requirements) {
      if (r.type == 'text') {
        _answerControllers[r.question] = TextEditingController();
      }
    }
  }

  @override
  void dispose() {
    for (final c in _answerControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<GigExtra> get _selectedExtras =>
      widget.gig.extras.where((e) => _selectedExtraIds.contains(e.id)).toList();

  Map<String, String> get _answers => {
    for (final e in _answerControllers.entries) e.key: e.value.text.trim(),
    ..._choiceAnswers,
  };

  Future<void> _placeOrder() async {
    final store = TalaashScope.of(context);
    final answerError = validateRequirementAnswers(
      widget.gig.requirements,
      _answers,
    );
    if (answerError != null) {
      setState(() => _error = answerError);
      return;
    }
    setState(() {
      _placing = true;
      _error = null;
    });
    try {
      final orderId = await _repo.createOrder(
        gig: widget.gig,
        package: widget.package,
        extras: _selectedExtras,
        requirementAnswers: _answers,
        buyerName: store.name,
      );
      if (!mounted) return;
      toast(context, 'Order placed. Fund escrow to start the work.');
      Navigator.of(
        context,
      ).pushReplacementNamed('/marketplace_order', arguments: orderId);
    } on MarketplaceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gig = widget.gig;
    final package = widget.package;
    final total = orderTotal(package, _selectedExtras);
    final days = orderDeliveryDays(package, _selectedExtras);
    return TPage(
      title: 'Review and order',
      subtitle: gig.title,
      tag: 'MARKETPLACE / CHECKOUT',
      children: [
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tTitle('${package.name} package', size: 18),
              const SizedBox(height: 8),
              for (final feature in package.features)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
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
              const Divider(height: 24),
              _row('Package', formatPkr(package.price)),
              for (final extra in _selectedExtras)
                _row(extra.title, formatPkr(extra.price)),
              _row('Delivery time', '$days day${days == 1 ? '' : 's'}'),
              _row('Revisions', '${package.revisions}'),
              const Divider(height: 24),
              _row('Total (escrow)', formatPkr(total), bold: true),
              const SizedBox(height: 8),
              secondary(
                'You pay by JazzCash or Easypaisa after placing the order. '
                'The money stays in escrow and is released to '
                '${gig.sellerName} only after you accept the delivery.',
              ),
            ],
          ),
        ),
        if (gig.extras.isNotEmpty) ...[
          sectionHeader('Gig extras'),
          TCard(
            padding: 8,
            child: Column(
              children: [
                for (final extra in gig.extras)
                  CheckboxListTile(
                    value: _selectedExtraIds.contains(extra.id),
                    onChanged: _placing
                        ? null
                        : (v) => setState(() {
                            if (v == true) {
                              _selectedExtraIds.add(extra.id);
                            } else {
                              _selectedExtraIds.remove(extra.id);
                            }
                          }),
                    title: Text(
                      extra.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      [
                        if (extra.description.isNotEmpty) extra.description,
                        if (extra.extraDays > 0)
                          '+${extra.extraDays} day${extra.extraDays == 1 ? '' : 's'}',
                      ].join(' · '),
                    ),
                    secondary: Text(
                      formatPkr(extra.price),
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (gig.requirements.isNotEmpty) ...[
          sectionHeader('Seller requirements'),
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                secondary(
                  'Answer these so ${gig.sellerName} can start without delays.',
                ),
                const SizedBox(height: 16),
                for (final r in gig.requirements) ...[
                  Text(
                    r.required ? '${r.question} *' : r.question,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (r.type == 'choice')
                    Wrap(
                      spacing: 7,
                      runSpacing: 6,
                      children: [
                        for (final option in r.options)
                          ChoiceChip(
                            label: Text(option),
                            selected: _choiceAnswers[r.question] == option,
                            onSelected: (_) => setState(
                              () => _choiceAnswers[r.question] = option,
                            ),
                          ),
                      ],
                    )
                  else
                    TextField(
                      controller: _answerControllers[r.question],
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'Your answer',
                      ),
                    ),
                  const SizedBox(height: 18),
                ],
              ],
            ),
          ),
        ],
        if (_error != null) ...[
          TCard(
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Colors.redAccent,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(_error!)),
              ],
            ),
          ),
        ],
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _placing ? null : _placeOrder,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 17),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            icon: _placing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.lock_outline_rounded),
            label: Text(
              _placing ? 'Placing order…' : 'Place order · ${formatPkr(total)}',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 15.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _row(String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
            fontSize: bold ? 17 : 14,
          ),
        ),
      ],
    ),
  );
}
