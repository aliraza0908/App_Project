import 'dart:typed_data';

/// Domain interface for image uploads (Clean Architecture: views and
/// ViewModels depend on this, never on Firebase Storage directly).
abstract class MediaRepository {
  /// Uploads image bytes under users/{uid}/{folder}/ and returns the
  /// public download URL. [onProgress] reports 0.0–1.0.
  Future<String> uploadImage({
    required String uid,
    required String folder, // profile | posts | gigs | portfolio
    required Uint8List bytes,
    required String filename,
    void Function(double progress)? onProgress,
  });

  /// Uploads a manual-payment screenshot under
  /// payments/{applicationId}/{uid}/ and returns the download URL.
  /// Only the payer writes; payer + admin read (storage.rules).
  Future<String> uploadPaymentScreenshot({
    required String applicationId,
    required String uid,
    required Uint8List bytes,
    required String filename,
    void Function(double progress)? onProgress,
  });
}

class MediaException implements Exception {
  const MediaException(this.message);
  final String message;
  @override
  String toString() => message;
}
