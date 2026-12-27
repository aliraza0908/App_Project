import '../../../shared/pick_photo.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../domain/manual_payment.dart';

/// Fund escrow with a manual JazzCash / Easypaisa payment.
///
/// The payer sends the amount to the Talaash number, then submits the
/// Transaction ID (TID) and an optional screenshot. The payment moves
/// to "pending verification" until an admin confirms it, after which
/// the escrow is funded.
class ManualPaymentPage extends StatefulWidget {
  const ManualPaymentPage({super.key});

  @override
  State<ManualPaymentPage> createState() => _ManualPaymentPageState();
}

class _ManualPaymentPageState extends State<ManualPaymentPage> {
  String _method = 'jazzcash';
  final _tidController = TextEditingController();
  final _payerNumberController = TextEditingController();
  Uint8List? _screenshotBytes;
  String? _screenshotName;
  bool _submitting = false;
  double _uploadProgress = 0;

  @override
  void dispose() {
    _tidController.dispose();
    _payerNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final application =
        ModalRoute.of(context)?.settings.arguments as TApplication?;
    if (application == null) {
      return const TPage(
        title: 'Fund escrow',
        tag: 'CLIENT / PAYMENTS',
        children: [
          TCard(
            child: Text(
              'No application selected. Please open this screen from an application payment.',
            ),
          ),
        ],
      );
    }
    final a = application;
    if (a.amount <= 0) {
      return const TPage(
        title: 'Fund escrow',
        tag: 'CLIENT / PAYMENTS',
        children: [
          TCard(
            child: Text(
              'This application has no valid amount to fund. Please contact the other person or support.',
            ),
          ),
        ],
      );
    }
    return TPage(
      title: 'Fund escrow',
      subtitle:
          'Pay securely with JazzCash or Easypaisa. Your money stays in escrow until the work is complete.',
      tag: 'CLIENT / PAYMENTS',
      children: [
        TCard(
          color: Pal.lilac,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              secondary(
                a.targetTitle.isEmpty ? 'Application payment' : a.targetTitle,
              ),
              const SizedBox(height: 6),
              tTitle('PKR ${a.amount}', size: 30),
              const SizedBox(height: 4),
              secondary('Escrow amount to pay'),
            ],
          ),
        ),
        sectionHeader('Choose a payment method'),
        for (final entry in manualPaymentMethods.entries)
          _methodCard(entry.key, entry.value),
        sectionHeader('Payment details'),
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailRow('Method', manualPaymentMethodLabel(_method)),
              _detailRow('Account title', manualPaymentAccountTitle),
              Row(
                children: [
                  Expanded(
                    child: _detailRow(
                      'Account number',
                      manualPaymentNumberDisplay,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy account number',
                    icon: const Icon(Icons.copy_rounded),
                    onPressed: () async {
                      await Clipboard.setData(
                        const ClipboardData(text: manualPaymentNumber),
                      );
                      if (context.mounted)
                        toast(context, 'Account number copied');
                    },
                  ),
                ],
              ),
              _detailRow('Amount', 'PKR ${a.amount}'),
            ],
          ),
        ),
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tTitle('How to pay', size: 18),
              const SizedBox(height: 8),
              secondary(
                '1. Open your ${manualPaymentMethodLabel(_method)} app and send '
                'PKR ${a.amount} to $manualPaymentNumberDisplay '
                '($manualPaymentAccountTitle).',
              ),
              secondary(
                '2. After sending, note the Transaction ID (TID) from your receipt.',
              ),
              secondary(
                '3. Enter the TID below and submit. You can also attach a '
                'screenshot of the receipt (optional).',
              ),
              secondary(
                '4. Our team will verify your payment. Once verified, the '
                'escrow status will change to Funded.',
              ),
            ],
          ),
        ),
        sectionHeader('Submit payment proof'),
        TextField(
          controller: _payerNumberController,
          enabled: !_submitting,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: 'Your ${manualPaymentMethodLabel(_method)} number',
            hintText: '03XX-XXXXXXX',
            helperText:
                'The number you sent the payment from. Required for verification and refunds.',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _tidController,
          enabled: !_submitting,
          keyboardType: TextInputType.text,
          decoration: const InputDecoration(
            labelText: 'Transaction ID (TID)',
            hintText: 'Enter the TID from your payment receipt',
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _submitting ? null : _pickScreenshot,
          icon: const Icon(Icons.image_outlined),
          label: Text(
            _screenshotName ?? 'Attach payment screenshot (optional)',
          ),
        ),
        if (_screenshotBytes != null) ...[
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(
              _screenshotBytes!,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
        ],
        if (_submitting && _screenshotBytes != null) ...[
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: _uploadProgress > 0 ? _uploadProgress : null,
          ),
        ],
        const SizedBox(height: 16),
        TButton(
          _submitting ? 'Submitting…' : 'Submit payment for verification',
          icon: Icons.verified_outlined,
          onTap: _submitting ? () {} : () => _submit(a),
        ),
        const SizedBox(height: 8),
        secondary(
          'Please double-check the account number and amount before sending. '
          'Payments sent to a wrong number cannot be recovered by Talaash.',
        ),
      ],
    );
  }

  Widget _methodCard(String value, String label) {
    final selected = _method == value;
    return TCard(
      child: InkWell(
        onTap: _submitting ? null : () => setState(() => _method = value),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: Pal.purple,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  secondary(
                    '$manualPaymentNumberDisplay · $manualPaymentAccountTitle',
                  ),
                ],
              ),
            ),
            if (selected) tag('Selected'),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        secondary(label),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );

  Future<void> _pickScreenshot() async {
    final file = await pickPhoto(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 75,
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _screenshotBytes = bytes;
      _screenshotName = file.name;
    });
  }

  Future<void> _submit(TApplication a) async {
    if (a.amount <= 0) {
      toast(context, 'This application has no valid amount to fund.');
      return;
    }
    final payerNumber = _payerNumberController.text.trim();
    if (normalizePkMobile(payerNumber) == null) {
      toast(
        context,
        'Enter the JazzCash/Easypaisa number you paid from (03XX-XXXXXXX).',
      );
      return;
    }
    final tid = _tidController.text.trim();
    if (!isValidTid(tid)) {
      toast(
        context,
        'Please enter a valid Transaction ID (TID) from your payment receipt.',
      );
      return;
    }
    final store = TalaashScope.of(context);
    setState(() {
      _submitting = true;
      _uploadProgress = 0;
    });
    try {
      await store.submitManualPayment(
        a,
        paymentMethod: _method,
        tid: tid,
        payerNumber: payerNumber,
        screenshotBytes: _screenshotBytes,
        screenshotName: _screenshotName,
        onProgress: (p) {
          if (mounted) setState(() => _uploadProgress = p);
        },
      );
      if (!mounted) return;
      toast(
        context,
        'Payment submitted. It is now pending verification by our team.',
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      toast(context, '$e');
    }
  }
}
