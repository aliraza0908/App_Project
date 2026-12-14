import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import '../domain/media_repository.dart';

/// Firebase Storage implementation. Paths are owner-scoped
/// (users/{uid}/...) and enforced again in storage.rules:
/// owner-write, signed-in read, image types only, 5 MB limit.
/// Images are resized/compressed at pick time (image_picker
/// maxWidth 1200, quality 75) before they reach this layer.
class FirebaseMediaRepository implements MediaRepository {
  FirebaseMediaRepository({FirebaseStorage? storage}) : _storageOverride = storage;
  final FirebaseStorage? _storageOverride;
  FirebaseStorage get _storage => _storageOverride ?? FirebaseStorage.instance;

  static const maxBytes = 5 * 1024 * 1024;

  String _contentType(String filename) {
    final ext = filename.toLowerCase().split('.').last;
    return switch (ext) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
  }

  @override
  Future<String> uploadImage({
    required String uid,
    required String folder,
    required Uint8List bytes,
    required String filename,
    void Function(double progress)? onProgress,
  }) {
    final safeName = filename.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return _upload(
      'users/$uid/$folder/${DateTime.now().millisecondsSinceEpoch}_$safeName',
      bytes: bytes,
      filename: filename,
      onProgress: onProgress,
    );
  }

  @override
  Future<String> uploadPaymentScreenshot({
    required String applicationId,
    required String uid,
    required Uint8List bytes,
    required String filename,
    void Function(double progress)? onProgress,
  }) {
    final safeName = filename.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return _upload(
      'payments/$applicationId/$uid/${DateTime.now().millisecondsSinceEpoch}_$safeName',
      bytes: bytes,
      filename: filename,
      onProgress: onProgress,
    );
  }

  Future<String> _upload(
    String path, {
    required Uint8List bytes,
    required String filename,
    void Function(double progress)? onProgress,
  }) async {
    if (bytes.length > maxBytes) {
      throw const MediaException('Image is larger than 5 MB. Choose a smaller image.');
    }
    try {
      final ref = _storage.ref(path);
      final task = ref.putData(
        bytes,
        SettableMetadata(contentType: _contentType(filename)),
      );
      final sub = task.snapshotEvents.listen((snap) {
        if (snap.totalBytes > 0) {
          onProgress?.call(snap.bytesTransferred / snap.totalBytes);
        }
      }, onError: (_) {});
      final snapshot = await task;
      await sub.cancel();
      onProgress?.call(1);
      return await snapshot.ref.getDownloadURL();
    } on FirebaseException catch (e) {
      throw MediaException(switch (e.code) {
        'unauthorized' => 'Upload not allowed. Please sign in again.',
        'canceled' => 'Upload cancelled.',
        _ => 'Upload failed. Check your connection and try again.',
      });
    }
  }
}
