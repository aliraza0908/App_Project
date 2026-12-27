import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/deep_link.dart';
import '../../../core/router.dart';
import '../../../shared/widgets/pieces.dart';

/// QR scanner for Talaash profile codes.
///
/// A scanned code is accepted only when it is a Talaash profile
/// deep link; any other QR content is rejected with a clear message
/// instead of opening an arbitrary URL. Pasting a profile link is
/// supported as a fallback when camera access is unavailable.
class QrScanPage extends StatefulWidget {
  const QrScanPage({super.key});

  @override
  State<QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends State<QrScanPage> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  final TextEditingController _manualLink = TextEditingController();
  bool _handled = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    _manualLink.dispose();
    super.dispose();
  }

  void _open(String? raw) {
    if (_handled) return;
    final link = profileDeepLinkFromQr(raw);
    if (link == null) {
      setState(
        () => _error =
            'This is not a Talaash profile QR code. Scan a profile QR from Talaash.',
      );
      return;
    }
    _handled = true;
    _controller.stop();
    Navigator.of(
      context,
    ).pushReplacementNamed('/${link.routeName}', arguments: link.argument);
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.trim().isNotEmpty) {
        _open(value);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return TPage(
      title: 'Scan profile QR',
      subtitle: 'Point your camera at a Talaash profile QR code.',
      tag: 'NETWORK / QR SCAN',
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: 380,
            child: MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
              errorBuilder: (context, error) => ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.no_photography_outlined, size: 42),
                        const SizedBox(height: 12),
                        const Text(
                          'Camera is unavailable. Allow camera access, or paste the profile link below.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => _controller.start(),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Try camera again'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 18),
        TextField(
          controller: _manualLink,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'Or paste a Talaash profile link',
            hintText: 'https://talaash.microx.tech/u/username',
            prefixIcon: Icon(Icons.link_outlined),
            border: OutlineInputBorder(),
          ),
          onSubmitted: _open,
        ),
        const SizedBox(height: 12),
        TButton(
          'Open profile',
          icon: Icons.person_search_outlined,
          onTap: () => _open(_manualLink.text),
        ),
        const SizedBox(height: 10),
        TButton(
          'Back to network',
          outline: true,
          icon: Icons.people_outline,
          onTap: () => Nav.replace(context, 'people_discovery'),
        ),
      ],
    );
  }
}
