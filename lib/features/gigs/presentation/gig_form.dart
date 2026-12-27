import '../../../shared/pick_photo.dart';
import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme.dart';
import '../../../core/validators.dart';
import '../../../data/store.dart';
import '../domain/entities/gig.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../ai/smart_helper.dart';
import '../../product/domain/product_logic.dart';

/// Shared form for Create Gig and Edit Gig (same fields, same validation).
class GigFormScreen extends StatefulWidget {
  const GigFormScreen({super.key, this.initial});

  /// null = create a new gig, otherwise edit this gig.
  final Gig? initial;

  @override
  State<GigFormScreen> createState() => _GigFormScreenState();
}

class _GigFormScreenState extends State<GigFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initial?.title ?? '');
  late final _price = TextEditingController(
    text: widget.initial == null ? '' : '${widget.initial!.price}',
  );
  late final _days = TextEditingController(
    text: widget.initial == null ? '' : '${widget.initial!.deliveryDays}',
  );
  late final _description = TextEditingController(
    text: widget.initial?.description ?? '',
  );
  late final _email = TextEditingController(
    text: widget.initial?.contactEmail ?? '',
  );
  late String? _category = widget.initial?.category;
  // Package tiers: Basic mirrors price/days above; Standard and
  // Premium are editable. Defaults derive from the base price.
  late final _stdPrice = TextEditingController(
    text: widget.initial == null
        ? ''
        : '${widget.initial!.effectivePackages[1].price}',
  );
  late final _stdDays = TextEditingController(
    text: widget.initial == null
        ? ''
        : '${widget.initial!.effectivePackages[1].deliveryDays}',
  );
  late final _stdFeatures = TextEditingController(
    text: widget.initial == null
        ? ''
        : widget.initial!.effectivePackages[1].features.join(', '),
  );
  late final _prmPrice = TextEditingController(
    text: widget.initial == null
        ? ''
        : '${widget.initial!.effectivePackages[2].price}',
  );
  late final _prmDays = TextEditingController(
    text: widget.initial == null
        ? ''
        : '${widget.initial!.effectivePackages[2].deliveryDays}',
  );
  late final _prmFeatures = TextEditingController(
    text: widget.initial == null
        ? ''
        : widget.initial!.effectivePackages[2].features.join(', '),
  );
  late bool _isActive = widget.initial?.isActive ?? true;
  bool _saving = false;
  Uint8List? _imageBytes;
  String? _imageName;
  double _uploadProgress = 0;
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;

  bool get _isEdit => widget.initial != null;

  @override
  void dispose() {
    _title.dispose();
    _price.dispose();
    _days.dispose();
    _description.dispose();
    _email.dispose();
    _stdPrice.dispose();
    _stdDays.dispose();
    _stdFeatures.dispose();
    _prmPrice.dispose();
    _prmDays.dispose();
    _prmFeatures.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    final basePrice = int.parse(_price.text.trim());
    final baseDays = int.parse(_days.text.trim());
    final defaults = defaultPackages(basePrice, baseDays);
    List<String> featuresOf(TextEditingController c, List<String> fallback) {
      final list = c.text
          .split(',')
          .map((f) => f.trim())
          .where((f) => f.isNotEmpty)
          .toList();
      return list.isEmpty ? fallback : list;
    }

    final packages = <GigPackage>[
      defaults[0],
      GigPackage(
        name: 'Standard',
        price: int.tryParse(_stdPrice.text.trim()) ?? defaults[1].price,
        deliveryDays:
            int.tryParse(_stdDays.text.trim()) ?? defaults[1].deliveryDays,
        revisions: 2,
        features: featuresOf(_stdFeatures, defaults[1].features),
      ),
      GigPackage(
        name: 'Premium',
        price: int.tryParse(_prmPrice.text.trim()) ?? defaults[2].price,
        deliveryDays:
            int.tryParse(_prmDays.text.trim()) ?? defaults[2].deliveryDays,
        revisions: 3,
        features: featuresOf(_prmFeatures, defaults[2].features),
      ),
    ];
    final packageError = validatePackages(packages);
    if (packageError != null) {
      toast(context, packageError);
      return;
    }
    final gig = Gig(
      id: widget.initial?.id ?? '',
      title: _title.text.trim(),
      category: _category!,
      price: basePrice,
      deliveryDays: baseDays,
      description: _description.text.trim(),
      contactEmail: _email.text.trim(),
      isActive: _isActive,
      imageUrl: widget.initial?.imageUrl ?? '',
      packages: packages,
    );
    if (_isEdit && _imageBytes == null && gig.hasSameContent(widget.initial!)) {
      toast(context, 'No changes to save');
      return;
    }
    setState(() => _saving = true);
    try {
      var gigToSave = gig;
      if (_imageBytes != null && _imageName != null) {
        final url = await TalaashScope.of(context).uploadImage(
          'gigs',
          _imageBytes!,
          _imageName!,
          onProgress: (v) {
            if (mounted) setState(() => _uploadProgress = v);
          },
        );
        gigToSave = Gig(
          id: gig.id,
          title: gig.title,
          category: gig.category,
          price: gig.price,
          deliveryDays: gig.deliveryDays,
          description: gig.description,
          contactEmail: gig.contactEmail,
          isActive: gig.isActive,
          imageUrl: url,
          packages: gig.packages,
        );
      }
      if (_isEdit) {
        await TalaashScope.gigs(context).updateGig(gigToSave);
      } else {
        await TalaashScope.gigs(context).createGig(gigToSave);
      }
      if (!mounted) return;
      if (!_isEdit) {
        TalaashScope.of(context).alertMatchingMembers(
          title: gigToSave.title,
          description: gigToSave.description,
          category: gigToSave.category,
          kind: 'gig',
        );
      }
      toast(
        context,
        _isEdit ? 'Gig updated successfully' : 'Gig created successfully',
      );
      _backToList();
    } on GigException catch (e) {
      if (mounted) toast(context, e.message);
    } catch (e) {
      if (mounted) {
        toast(
          context,
          'Could not save the gig. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Returns to My Gigs (pops to it if it is already on the stack).
  void _backToList() {
    final navigator = Navigator.of(context);
    var found = false;
    navigator.popUntil((route) {
      if (route.settings.name == '/my_gigs') found = true;
      return found || route.isFirst;
    });
    if (!found) navigator.pushNamed('/my_gigs');
  }

  InputDecoration _decoration(
    String label, {
    String? helper,
    String? prefix,
    String? hint,
  }) => InputDecoration(
    hintText: hint ?? label,
    helperText: helper,
    prefixText: prefix,
    prefixStyle: const TextStyle(
      fontWeight: FontWeight.w800,
      color: Pal.tealDeep,
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
    ),
  );

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 18);
    return PopScope(
      canPop: !_saving,
      child: TPage(
        title: _isEdit ? 'Edit gig' : 'Create a gig',
        subtitle: _isEdit
            ? 'Update the details below. Only this gig will change.'
            : 'Describe the service you offer. It is saved to your account in the cloud.',
        tag: 'STUDENT / MY GIGS',
        children: [
          TCard(
            child: Form(
              key: _form,
              autovalidateMode: _autovalidate,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Gig title'),
                  TextFormField(
                    controller: _title,
                    enabled: !_saving,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _decoration(
                      'Gig title',
                      hint: 'I will build your Flutter app UI',
                      helper: '5–60 characters, must be unique',
                    ),
                    validator: GigValidators.title,
                  ),
                  gap,
                  _label('Category'),
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: _decoration('Category'),
                    items: [
                      for (final c in gigCategories)
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: _saving
                        ? null
                        : (v) => setState(() => _category = v),
                    validator: GigValidators.category,
                  ),
                  gap,
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Price'),
                            TextFormField(
                              controller: _price,
                              enabled: !_saving,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: _decoration(
                                'Price',
                                prefix: 'PKR ',
                                helper: '500 – 500,000',
                              ),
                              validator: GigValidators.price,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Delivery (days)'),
                            TextFormField(
                              controller: _days,
                              enabled: !_saving,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: _decoration(
                                'Delivery (days)',
                                helper: '1 – 60',
                              ),
                              validator: GigValidators.deliveryDays,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  gap,
                  _label('Description'),
                  TextFormField(
                    controller: _description,
                    enabled: !_saving,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _decoration(
                      'Description',
                      hint: 'What is included, delivery and revisions...',
                      helper: '20–500 characters',
                    ),
                    validator: GigValidators.description,
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: _saving
                          ? null
                          : () async {
                              if (_description.text.trim().isNotEmpty) {
                                final replace = await confirmAction(
                                  context,
                                  title: 'Replace your description?',
                                  message:
                                      'The smart helper will overwrite the description you already wrote.',
                                  confirmLabel: 'Replace it',
                                  destructive: false,
                                );
                                if (!replace || !mounted) return;
                              }
                              final store = TalaashScope.of(context);
                              setState(
                                () => _description.text =
                                    SmartHelper.gigDescription(
                                      title: _title.text,
                                      category: _category ?? '',
                                      existing: '',
                                      skills: store.skills,
                                    ),
                              );
                              if (mounted) {
                                toast(
                                  context,
                                  'Smart draft added — edit it before saving',
                                );
                              }
                            },
                      icon: const Icon(Icons.auto_awesome, size: 17),
                      label: const Text('Smart description helper (on-device)'),
                    ),
                  ),
                  gap,
                  _label('Contact email'),
                  TextFormField(
                    controller: _email,
                    enabled: !_saving,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _decoration(
                      'Contact email',
                      hint: 'you@example.com',
                    ),
                    validator: GigValidators.email,
                  ),
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    onPressed: _saving
                        ? null
                        : () async {
                            try {
                              final file = await pickPhoto(
                                source: ImageSource.gallery,
                                maxWidth: 1200,
                                imageQuality: 75,
                              );
                              if (file == null || !mounted) return;
                              final size = await file.length();
                              if (size > 5 * 1024 * 1024) {
                                if (mounted) {
                                  toast(
                                    context,
                                    'Choose an image smaller than 5 MB',
                                  );
                                }
                                return;
                              }
                              final bytes = await file.readAsBytes();
                              if (!mounted) return;
                              setState(() {
                                _imageBytes = bytes;
                                _imageName = file.name;
                              });
                            } catch (e) {
                              if (mounted) {
                                toast(
                                  context,
                                  'Could not select that image. Please try another one.',
                                );
                              }
                            }
                          },
                    icon: const Icon(Icons.image_outlined),
                    label: Text(
                      _imageName ??
                          ((widget.initial?.imageUrl.isNotEmpty ?? false)
                              ? 'Change gig image'
                              : 'Add gig image'),
                    ),
                  ),
                  if (_imageBytes != null) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(
                        _imageBytes!,
                        height: 160,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                  if (_saving && _imageBytes != null) ...[
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: _uploadProgress > 0 ? _uploadProgress : null,
                    ),
                  ],
                  const SizedBox(height: 6),
                  const Divider(),
                  const SizedBox(height: 6),
                  sectionHeader('Packages'),
                  const SizedBox(height: 4),
                  const Text(
                    'Basic uses the price and delivery above. Set Standard and Premium tiers, or leave blank for smart defaults. Each higher tier must cost more.',
                  ),
                  gap,
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Standard price'),
                            TextFormField(
                              controller: _stdPrice,
                              enabled: !_saving,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: _decoration(
                                'Standard price',
                                prefix: 'PKR ',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Standard delivery (days)'),
                            TextFormField(
                              controller: _stdDays,
                              enabled: !_saving,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: _decoration(
                                'Standard delivery (days)',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  gap,
                  _label('Standard features'),
                  TextFormField(
                    controller: _stdFeatures,
                    enabled: !_saving,
                    decoration: _decoration(
                      'Standard features',
                      hint: 'Source code, 2 revisions, priority support',
                      helper: 'Separate features with commas',
                    ),
                  ),
                  gap,
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Premium price'),
                            TextFormField(
                              controller: _prmPrice,
                              enabled: !_saving,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: _decoration(
                                'Premium price',
                                prefix: 'PKR ',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _label('Premium delivery (days)'),
                            TextFormField(
                              controller: _prmDays,
                              enabled: !_saving,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: _decoration(
                                'Premium delivery (days)',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  gap,
                  _label('Premium features'),
                  TextFormField(
                    controller: _prmFeatures,
                    enabled: !_saving,
                    decoration: _decoration(
                      'Premium features',
                      hint: 'Source code, 2 revisions, priority support',
                      helper: 'Separate features with commas',
                    ),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Active'),
                    subtitle: Text(
                      _isActive
                          ? 'Clients can see this gig'
                          : 'Paused — hidden from clients',
                    ),
                    value: _isActive,
                    onChanged: _saving
                        ? null
                        : (v) => setState(() => _isActive = v),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: Pal.olive,
                        foregroundColor: Pal.plumDeep,
                        padding: const EdgeInsets.symmetric(vertical: 17),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Pal.plumDeep,
                              ),
                            )
                          : const Icon(Icons.check_rounded, size: 18),
                      label: Text(
                        _saving
                            ? 'Saving…'
                            : _isEdit
                            ? 'Save changes'
                            : 'Create gig',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
