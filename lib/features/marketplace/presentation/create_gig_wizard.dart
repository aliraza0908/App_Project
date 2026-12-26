import '../../../shared/pick_photo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../data/marketplace_repository.dart';
import '../domain/marketplace_logic.dart';

class _PackageDraft {
  _PackageDraft(this.name, {required String features, required int revisions})
    : price = TextEditingController(),
      days = TextEditingController(),
      revisions = TextEditingController(text: '$revisions'),
      features = TextEditingController(text: features);
  final String name;
  final TextEditingController price, days, revisions, features;
  void dispose() {
    price.dispose();
    days.dispose();
    revisions.dispose();
    features.dispose();
  }

  GigPackage toPackage() => GigPackage(
    name: name,
    price: int.tryParse(price.text.trim()) ?? 0,
    deliveryDays: int.tryParse(days.text.trim()) ?? 0,
    revisions: int.tryParse(revisions.text.trim()) ?? 0,
    features: features.text
        .split(RegExp(r'[,\n]'))
        .map((f) => f.trim())
        .where((f) => f.isNotEmpty)
        .toList(),
  );
}

class _ExtraDraft {
  final title = TextEditingController();
  final description = TextEditingController();
  final price = TextEditingController();
  final days = TextEditingController(text: '0');
  void dispose() {
    title.dispose();
    description.dispose();
    price.dispose();
    days.dispose();
  }
}

class _FaqDraft {
  final question = TextEditingController();
  final answer = TextEditingController();
  void dispose() {
    question.dispose();
    answer.dispose();
  }
}

class _RequirementDraft {
  final question = TextEditingController();
  final options = TextEditingController();
  bool required = true;
  String type = 'text';
  void dispose() {
    question.dispose();
    options.dispose();
  }
}

/// Create-a-gig wizard (Fiverr flow): 1 Overview, 2 Pricing,
/// 3 Description & FAQ, 4 Requirements, 5 Gallery, 6 Publish.
/// Writes the gig (packages/extras/faqs/requirements/category) to
/// Firestore through [MarketplaceRepository.createGig].
class MarketplaceCreateGigPage extends StatefulWidget {
  const MarketplaceCreateGigPage({super.key});
  @override
  State<MarketplaceCreateGigPage> createState() =>
      _MarketplaceCreateGigPageState();
}

class _MarketplaceCreateGigPageState extends State<MarketplaceCreateGigPage> {
  final _repo = MarketplaceRepository();
  int _step = 0;
  bool _publishing = false;
  String? _error;

  // Step 1: overview
  final _title = TextEditingController();
  String _category = marketplaceCategories.first;
  String _subcategory = '';
  final _tags = TextEditingController();

  // Step 2: pricing
  final _packages = [
    _PackageDraft(
      'Basic',
      features: 'Core deliverable, 1 revision, Chat support',
      revisions: 1,
    ),
    _PackageDraft(
      'Standard',
      features:
          'Everything in Basic, 2 revisions, Source files included, Priority chat support',
      revisions: 2,
    ),
    _PackageDraft(
      'Premium',
      features:
          'Everything in Standard, 3 revisions, Fast-track queue, 30 days post-delivery support',
      revisions: 3,
    ),
  ];
  final List<_ExtraDraft> _extras = [];

  // Step 3: description & FAQ
  final _description = TextEditingController();
  final List<_FaqDraft> _faqs = [];

  // Step 4: requirements
  final List<_RequirementDraft> _requirements = [];

  // Step 5: gallery
  final List<({Uint8List bytes, String name})> _gallery = [];

  // Step 6: publish
  bool _isActive = true;

  static const _stepTitles = [
    'Overview',
    'Pricing',
    'Description & FAQ',
    'Requirements',
    'Gallery',
    'Publish',
  ];

  @override
  void dispose() {
    _title.dispose();
    _tags.dispose();
    _description.dispose();
    for (final p in _packages) {
      p.dispose();
    }
    for (final e in _extras) {
      e.dispose();
    }
    for (final f in _faqs) {
      f.dispose();
    }
    for (final r in _requirements) {
      r.dispose();
    }
    super.dispose();
  }

  List<String> get _tagList =>
      normalizeTags(_tags.text.split(',').map((t) => t.trim()));

  List<GigPackage> get _packageList =>
      _packages.map((p) => p.toPackage()).toList();

  List<GigExtra> get _extraList => [
    for (var i = 0; i < _extras.length; i++)
      GigExtra(
        id: 'extra_${i + 1}',
        title: _extras[i].title.text.trim(),
        description: _extras[i].description.text.trim(),
        price: int.tryParse(_extras[i].price.text.trim()) ?? 0,
        extraDays: int.tryParse(_extras[i].days.text.trim()) ?? 0,
      ),
  ];

  List<GigFaq> get _faqList => [
    for (final f in _faqs)
      GigFaq(question: f.question.text.trim(), answer: f.answer.text.trim()),
  ];

  List<GigRequirement> get _requirementList => [
    for (final r in _requirements)
      GigRequirement(
        question: r.question.text.trim(),
        required: r.required,
        type: r.type,
        options: r.options.text
            .split(',')
            .map((o) => o.trim())
            .where((o) => o.isNotEmpty)
            .toList(),
      ),
  ];

  String? _validateStep(int step) {
    return switch (step) {
      0 =>
        _title.text.trim().length < 15 || _title.text.trim().length > 120
            ? 'Gig title must be 15-120 characters. Start with "I will ...".'
            : null,
      1 =>
        validatePackages(_packageList) ??
            (_extraList.any((e) => e.title.isEmpty || e.price < 100)
                ? 'Each extra needs a title and a price of at least PKR 100.'
                : null),
      2 =>
        _description.text.trim().length < 120 ||
                _description.text.trim().length > 3000
            ? 'About this gig must be 120-3000 characters.'
            : _faqList.any((f) => f.question.isEmpty || f.answer.isEmpty)
            ? 'Every FAQ needs both a question and an answer.'
            : null,
      3 =>
        _requirementList.any(
              (r) =>
                  r.question.isEmpty ||
                  (r.type == 'choice' && r.options.length < 2),
            )
            ? 'Every requirement needs a question; choice questions need at least 2 options.'
            : null,
      _ => null,
    };
  }

  void _next() {
    final error = _validateStep(_step);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _error = null;
      if (_step < 5) _step++;
    });
  }

  void _fillSmartDefaults() {
    final basicPrice = int.tryParse(_packages[0].price.text.trim()) ?? 0;
    final basicDays = int.tryParse(_packages[0].days.text.trim()) ?? 0;
    if (basicPrice < 500 || basicDays < 1) {
      setState(
        () => _error =
            'Enter the Basic price (PKR 500+) and delivery days first, then use smart defaults.',
      );
      return;
    }
    final defaults = defaultPackages(basicPrice, basicDays);
    setState(() {
      _error = null;
      for (var i = 1; i < 3; i++) {
        _packages[i].price.text = '${defaults[i].price}';
        _packages[i].days.text = '${defaults[i].deliveryDays}';
      }
    });
  }

  Future<void> _pickGalleryImage() async {
    if (_gallery.length >= 3) {
      toast(context, 'You can add up to 3 gallery images.');
      return;
    }
    try {
      final file = await pickPhoto(
        source: ImageSource.gallery,
        maxWidth: 1400,
        imageQuality: 80,
      );
      if (file == null || !mounted) return;
      final size = await file.length();
      if (size > 5 * 1024 * 1024) {
        if (mounted) toast(context, 'Choose an image smaller than 5 MB.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() => _gallery.add((bytes: bytes, name: file.name)));
    } catch (_) {
      if (mounted) {
        toast(context, 'Could not select that image. Please try another one.');
      }
    }
  }

  Future<void> _publish() async {
    final store = TalaashScope.of(context);
    if (!store.canInteract) {
      setState(() => _error = store.verificationBanner);
      return;
    }
    final error = validateGigDraft(
      title: _title.text,
      category: _category,
      subcategory: _subcategory,
      tags: _tagList,
      description: _description.text,
      packages: _packageList,
      extras: _extraList,
      faqs: _faqList,
      requirements: _requirementList,
    );
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _publishing = true;
      _error = null;
    });
    try {
      final galleryUrls = <String>[];
      for (final image in _gallery) {
        galleryUrls.add(
          await store.uploadImage('gigs', image.bytes, image.name),
        );
      }
      await _repo.createGig(
        sellerName: store.name,
        contactEmail: store.email,
        title: _title.text,
        category: _category,
        subcategory: _subcategory,
        tags: _tagList,
        description: _description.text,
        packages: _packageList,
        extras: _extraList,
        faqs: _faqList,
        requirements: _requirementList,
        gallery: galleryUrls,
        isActive: _isActive,
      );
      store.alertMatchingMembers(
        title: _title.text.trim(),
        description: _description.text.trim(),
        category: _category,
        kind: 'gig',
      );
      if (!mounted) return;
      toast(
        context,
        _isActive
            ? 'Gig published to the marketplace.'
            : 'Gig saved as paused.',
      );
      Nav.replace(context, 'marketplace_seller');
    } on MarketplaceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not publish the gig. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TPage(
      title: 'Create a gig',
      subtitle: 'Step ${_step + 1} of 6 · ${_stepTitles[_step]}',
      tag: 'MARKETPLACE / CREATE GIG',
      children: [
        // Step indicator
        Row(
          children: [
            for (var i = 0; i < 6; i++) ...[
              Expanded(
                child: InkWell(
                  onTap: _publishing || i > _step
                      ? null
                      : () => setState(() {
                          _step = i;
                          _error = null;
                        }),
                  child: Column(
                    children: [
                      Container(
                        height: 5,
                        decoration: BoxDecoration(
                          color: i <= _step ? Pal.olive : Pal.line,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _stepTitles[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: i == _step
                              ? FontWeight.w900
                              : FontWeight.w600,
                          color: i == _step ? Pal.tealDeep : Pal.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (i < 5) const SizedBox(width: 6),
            ],
          ],
        ),
        const SizedBox(height: 18),
        switch (_step) {
          0 => _overviewStep(),
          1 => _pricingStep(),
          2 => _descriptionStep(),
          3 => _requirementsStep(),
          4 => _galleryStep(),
          _ => _publishStep(),
        },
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
        Row(
          children: [
            if (_step > 0)
              Expanded(
                child: TButton(
                  'Back',
                  outline: true,
                  icon: Icons.arrow_back_rounded,
                  onTap: _publishing
                      ? () {}
                      : () => setState(() {
                          _step--;
                          _error = null;
                        }),
                ),
              ),
            if (_step > 0) const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: _step < 5
                  ? TButton(
                      'Save & continue',
                      icon: Icons.arrow_forward_rounded,
                      onTap: _publishing ? () {} : _next,
                    )
                  : TButton(
                      _publishing ? 'Publishing…' : 'Publish gig',
                      icon: Icons.rocket_launch_outlined,
                      onTap: _publishing ? () {} : _publish,
                    ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
    ),
  );

  Widget _overviewStep() {
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Gig title'),
          TextField(
            controller: _title,
            maxLength: 120,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'I will build your Flutter app UI in 3 days',
              helperText: '15-120 characters. Start with "I will ...".',
            ),
          ),
          const SizedBox(height: 18),
          _label('Category'),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(hintText: 'Category'),
            items: [
              for (final c in marketplaceCategories)
                DropdownMenuItem(value: c, child: Text(c)),
            ],
            onChanged: (v) => setState(() {
              _category = v ?? _category;
              _subcategory = '';
            }),
          ),
          const SizedBox(height: 18),
          _label('Subcategory'),
          DropdownButtonFormField<String>(
            initialValue: _subcategory,
            decoration: const InputDecoration(hintText: 'Subcategory'),
            items: [
              const DropdownMenuItem(value: '', child: Text('None')),
              for (final s in subcategoriesFor(_category))
                DropdownMenuItem(value: s, child: Text(s)),
            ],
            onChanged: (v) => setState(() => _subcategory = v ?? ''),
          ),
          const SizedBox(height: 18),
          _label('Search tags'),
          TextField(
            controller: _tags,
            decoration: const InputDecoration(
              hintText: 'flutter, ui design, mobile app',
              helperText: 'Up to 10 tags, separated by commas.',
            ),
          ),
        ],
      ),
    );
  }

  Widget _numberField(
    String label,
    TextEditingController controller, {
    String? prefix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            hintText: label,
            prefixText: prefix,
            prefixStyle: const TextStyle(
              fontWeight: FontWeight.w800,
              color: Pal.tealDeep,
            ),
          ),
        ),
      ],
    );
  }

  Widget _pricingStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TCard(
          color: Pal.lilac,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              secondary(
                'Buyers compare Basic, Standard and Premium. Each higher '
                'package must cost more than the one below it.',
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _fillSmartDefaults,
                icon: const Icon(Icons.auto_awesome, size: 17),
                label: const Text('Fill Standard & Premium from Basic'),
              ),
            ],
          ),
        ),
        for (final p in _packages)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tTitle('${p.name} package', size: 18),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _numberField('Price', p.price, prefix: 'PKR '),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _numberField('Delivery (days)', p.days)),
                    const SizedBox(width: 12),
                    Expanded(child: _numberField('Revisions', p.revisions)),
                  ],
                ),
                const SizedBox(height: 16),
                _label('What is included'),
                TextField(
                  controller: p.features,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Source code, 2 revisions, priority support',
                    helperText: 'Separate features with commas.',
                  ),
                ),
              ],
            ),
          ),
        sectionHeader('Gig extras (optional)'),
        for (var i = 0; i < _extras.length; i++)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: tTitle('Extra ${i + 1}', size: 16)),
                    IconButton(
                      tooltip: 'Remove extra',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => setState(() {
                        _extras[i].dispose();
                        _extras.removeAt(i);
                      }),
                    ),
                  ],
                ),
                _label('Title'),
                TextField(
                  controller: _extras[i].title,
                  maxLength: 80,
                  decoration: const InputDecoration(
                    hintText: 'Extra fast delivery',
                  ),
                ),
                const SizedBox(height: 14),
                _label('Description (optional)'),
                TextField(
                  controller: _extras[i].description,
                  decoration: const InputDecoration(
                    hintText: 'What the buyer gets with this extra',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _numberField(
                        'Price',
                        _extras[i].price,
                        prefix: 'PKR ',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _numberField('Extra days', _extras[i].days),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (_extras.length < 10)
          OutlinedButton.icon(
            onPressed: () => setState(() => _extras.add(_ExtraDraft())),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add gig extra'),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _descriptionStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('About this gig'),
              TextField(
                controller: _description,
                maxLines: 8,
                maxLength: 3000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText:
                      'What you deliver, your process, what the buyer receives, and why they should choose you…',
                  helperText: '120-3000 characters.',
                ),
              ),
            ],
          ),
        ),
        sectionHeader('Frequently asked questions (optional)'),
        for (var i = 0; i < _faqs.length; i++)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: tTitle('FAQ ${i + 1}', size: 16)),
                    IconButton(
                      tooltip: 'Remove FAQ',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => setState(() {
                        _faqs[i].dispose();
                        _faqs.removeAt(i);
                      }),
                    ),
                  ],
                ),
                _label('Question'),
                TextField(
                  controller: _faqs[i].question,
                  decoration: const InputDecoration(
                    hintText: 'Do you provide source files?',
                  ),
                ),
                const SizedBox(height: 14),
                _label('Answer'),
                TextField(
                  controller: _faqs[i].answer,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Yes, with Standard and Premium packages.',
                  ),
                ),
              ],
            ),
          ),
        if (_faqs.length < 10)
          OutlinedButton.icon(
            onPressed: () => setState(() => _faqs.add(_FaqDraft())),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add FAQ'),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _requirementsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TCard(
          color: Pal.lilac,
          child: secondary(
            'Questions the buyer answers when ordering, so you can start '
            'work immediately after escrow is funded.',
          ),
        ),
        for (var i = 0; i < _requirements.length; i++)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: tTitle('Requirement ${i + 1}', size: 16)),
                    IconButton(
                      tooltip: 'Remove requirement',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => setState(() {
                        _requirements[i].dispose();
                        _requirements.removeAt(i);
                      }),
                    ),
                  ],
                ),
                _label('Question'),
                TextField(
                  controller: _requirements[i].question,
                  decoration: const InputDecoration(
                    hintText: 'Share your logo and brand colors',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _requirements[i].type,
                        decoration: const InputDecoration(
                          labelText: 'Answer type',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'text',
                            child: Text('Free text'),
                          ),
                          DropdownMenuItem(
                            value: 'choice',
                            child: Text('Multiple choice'),
                          ),
                        ],
                        onChanged: (v) =>
                            setState(() => _requirements[i].type = v ?? 'text'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Row(
                      children: [
                        const Text('Required'),
                        Switch(
                          value: _requirements[i].required,
                          onChanged: (v) =>
                              setState(() => _requirements[i].required = v),
                        ),
                      ],
                    ),
                  ],
                ),
                if (_requirements[i].type == 'choice') ...[
                  const SizedBox(height: 14),
                  _label('Options'),
                  TextField(
                    controller: _requirements[i].options,
                    decoration: const InputDecoration(
                      hintText: 'Minimal, Bold, Playful',
                      helperText: 'Separate options with commas (at least 2).',
                    ),
                  ),
                ],
              ],
            ),
          ),
        if (_requirements.length < 10)
          OutlinedButton.icon(
            onPressed: () =>
                setState(() => _requirements.add(_RequirementDraft())),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add requirement'),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _galleryStep() {
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          tTitle('Gig gallery', size: 18),
          const SizedBox(height: 8),
          secondary(
            'Add up to 3 images of your real work. The first image is the '
            'cover buyers see in the marketplace. Gigs without images show '
            'a category placeholder instead.',
          ),
          const SizedBox(height: 16),
          if (_gallery.isNotEmpty)
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (var i = 0; i < _gallery.length; i++)
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.memory(
                          _gallery[i].bytes,
                          width: 150,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Material(
                          color: Colors.white.withValues(alpha: .92),
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: 'Remove image',
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () =>
                                setState(() => _gallery.removeAt(i)),
                          ),
                        ),
                      ),
                      if (i == 0)
                        Positioned(left: 6, bottom: 6, child: tag('Cover')),
                    ],
                  ),
              ],
            ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _publishing ? null : _pickGalleryImage,
            icon: const Icon(Icons.image_outlined),
            label: Text(
              _gallery.isEmpty
                  ? 'Add cover image'
                  : 'Add another image (${_gallery.length}/3)',
            ),
          ),
        ],
      ),
    );
  }

  Widget _publishStep() {
    final packages = _packageList;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tag(_subcategory.isEmpty ? _category : _subcategory),
              const SizedBox(height: 10),
              tTitle(_title.text.trim(), size: 20),
              const SizedBox(height: 8),
              secondary(_description.text.trim()),
              const Divider(height: 28),
              for (final p in packages)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${p.name} · ${p.deliveryDays} days · '
                          '${p.revisions} revision${p.revisions == 1 ? '' : 's'}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        formatPkr(p.price),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              const Divider(height: 28),
              secondary(
                '${_extraList.length} extras · ${_faqList.length} FAQs · '
                '${_requirementList.length} buyer requirements · '
                '${_gallery.length} gallery images'
                '${_tagList.isEmpty ? '' : ' · Tags: ${_tagList.join(', ')}'}',
              ),
            ],
          ),
        ),
        TCard(
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Publish as live',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              _isActive
                  ? 'Buyers can see and order this gig immediately.'
                  : 'Saved as paused — hidden from buyers until you activate it.',
            ),
            value: _isActive,
            onChanged: (v) => setState(() => _isActive = v),
          ),
        ),
      ],
    );
  }
}
