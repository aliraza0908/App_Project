import 'dart:typed_data';

/// Domain interface for image uploads (Clean Architecture: views and
/// ViewModels depend on this, never on the upload provider directly).
abstract class MediaRepository {
  /// Uploads image bytes under talaash/{uid}/{folder} and returns the
  /// public image URL. [onProgress] reports 0.0–1.0.
  Future<String> uploadImage({
    required String uid,
    required String folder, // profile | posts | gigs | portfolio
    required Uint8List bytes,
    required String filename,
    void Function(double progress)? onProgress,
  });

  /// Uploads a post video (MP4/MOV/WebM) under talaash/{uid}/posts
  /// and returns the public video URL.
  Future<String> uploadVideo({
    required String uid,
    required Uint8List bytes,
    required String filename,
    void Function(double progress)? onProgress,
  });

  /// Uploads a manual-payment screenshot and returns its URL. The
  /// URL carries a long random id (unguessable) and is only stored on
  /// the application document, readable by payer + admin.
  /// Chat attachment: PDF (raw, max 10 MB) or photo (max 5 MB).
  Future<String> uploadAttachment({
    required String uid,
    required Uint8List bytes,
    required String filename,
  });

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
