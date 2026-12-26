import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../../core/config/cloudinary_config.dart';
import '../domain/media_repository.dart';

/// Cloudinary unsigned-upload implementation of [MediaRepository].
///
/// Replaces Firebase Storage (which needs the paid Blaze plan).
/// Uploads POST multipart form data to
/// `https://api.cloudinary.com/v1_1/{cloudName}/image/upload` with the
/// unsigned [CloudinaryConfig.uploadPreset], into folder
/// `talaash/{uid}/{folder}`; the returned `secure_url` is stored in
/// Firestore exactly like the old download URL was.
///
/// Limits kept from the Firebase version: 5 MB maximum, image types
/// only (jpg/png/webp/gif). Images are resized/compressed at pick
/// time (image_picker maxWidth 1200, quality 75) before they reach
/// this layer.
///
/// Privacy note: an unsigned preset means anyone who knows the URL
/// can view the image. Public images (profile/post/gig/portfolio)
/// are fine with that. Payment screenshots therefore get a long
/// random public_id (128 bits) so the URL cannot be guessed or
/// enumerated; the URL itself is only stored on the application
/// document, which Firestore rules restrict to payer + admin.
class CloudinaryMediaRepository implements MediaRepository {
  CloudinaryMediaRepository({http.Client? client}) : _clientOverride = client;

  final http.Client? _clientOverride;

  static const maxBytes = 5 * 1024 * 1024;
  static const maxVideoBytes = 20 * 1024 * 1024;
  static const _allowedExtensions = {'jpg', 'jpeg', 'png', 'webp', 'gif'};
  static const _allowedVideoExtensions = {'mp4', 'mov', 'webm'};

  @override
  Future<String> uploadImage({
    required String uid,
    required String folder, // profile | posts | gigs | portfolio
    required Uint8List bytes,
    required String filename,
    void Function(double progress)? onProgress,
  }) {
    return _upload(
      folder: 'talaash/$uid/$folder',
      publicId: _randomId(),
      bytes: bytes,
      filename: filename,
      onProgress: onProgress,
    );
  }

  @override
  Future<String> uploadVideo({
    required String uid,
    required Uint8List bytes,
    required String filename,
    void Function(double progress)? onProgress,
  }) {
    final ext = filename.toLowerCase().split('.').last;
    if (!_allowedVideoExtensions.contains(ext)) {
      throw const MediaException(
        'Only MP4, MOV or WebM videos can be uploaded.',
      );
    }
    if (bytes.length > maxVideoBytes) {
      throw const MediaException(
        'Video is larger than 20 MB. Choose a shorter video.',
      );
    }
    return _upload(
      folder: 'talaash/$uid/posts',
      publicId: _randomId(),
      bytes: bytes,
      filename: filename,
      onProgress: onProgress,
      resourceType: 'video',
      maxBytesOverride: maxVideoBytes,
      skipExtensionCheck: true,
    );
  }

  @override
  Future<String> uploadAttachment({
    required String uid,
    required Uint8List bytes,
    required String filename,
  }) {
    final ext = filename.toLowerCase().split('.').last;
    final isPdf = ext == 'pdf';
    if (!isPdf && !_allowedExtensions.contains(ext)) {
      throw const MediaException(
        'Only PDF or JPG/PNG/WebP photo attachments are allowed.',
      );
    }
    final max = isPdf ? 10 * 1024 * 1024 : maxBytes;
    if (bytes.length > max) {
      throw MediaException(
        isPdf
            ? 'PDF is larger than 10 MB. Choose a smaller file.'
            : 'Photo is larger than 5 MB. Choose a smaller photo.',
      );
    }
    return _upload(
      folder: 'talaash/$uid/chat',
      publicId: _randomId(),
      bytes: bytes,
      filename: filename,
      resourceType: isPdf ? 'raw' : 'image',
      maxBytesOverride: max,
      skipExtensionCheck: true,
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
    // Random public_id is essential here: unsigned uploads are
    // viewable by anyone holding the URL, so it must be unguessable.
    return _upload(
      folder: 'talaash/$uid/payments',
      publicId: _randomId(),
      bytes: bytes,
      filename: filename,
      onProgress: onProgress,
    );
  }

  bool _magicMatches(Uint8List b, String ext) {
    bool starts(List<int> sig) =>
        b.length >= sig.length &&
        List.generate(sig.length, (i) => b[i] == sig[i]).every((x) => x);
    return switch (ext) {
      'jpg' || 'jpeg' => starts([0xFF, 0xD8, 0xFF]),
      'png' => starts([0x89, 0x50, 0x4E, 0x47]),
      'webp' =>
        starts([0x52, 0x49, 0x46, 0x46]) &&
            b.length > 11 &&
            b[8] == 0x57 &&
            b[9] == 0x45,
      'gif' => starts([0x47, 0x49, 0x46, 0x38]),
      'pdf' => starts([0x25, 0x50, 0x44, 0x46]), // %PDF
      // MP4/MOV: 'ftyp' box at offset 4. WebM: EBML header.
      'mp4' || 'mov' =>
        b.length > 8 &&
            b[4] == 0x66 &&
            b[5] == 0x74 &&
            b[6] == 0x79 &&
            b[7] == 0x70,
      'webm' => starts([0x1A, 0x45, 0xDF, 0xA3]),
      _ => false,
    };
  }

  String _randomId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  MediaType _contentType(String filename) {
    final ext = filename.toLowerCase().split('.').last;
    return switch (ext) {
      'png' => MediaType('image', 'png'),
      'webp' => MediaType('image', 'webp'),
      'gif' => MediaType('image', 'gif'),
      'mp4' => MediaType('video', 'mp4'),
      'mov' => MediaType('video', 'quicktime'),
      'webm' => MediaType('video', 'webm'),
      _ => MediaType('image', 'jpeg'),
    };
  }

  Future<String> _upload({
    required String folder,
    required String publicId,
    required Uint8List bytes,
    required String filename,
    void Function(double progress)? onProgress,
    String resourceType = 'image',
    int? maxBytesOverride,
    bool skipExtensionCheck = false,
  }) async {
    if (!CloudinaryConfig.isConfigured) {
      throw const MediaException(
        'Image upload is not set up yet. Please try again later.',
      );
    }
    if (bytes.length > (maxBytesOverride ?? maxBytes)) {
      throw MediaException(
        resourceType == 'video'
            ? 'Video is larger than 20 MB. Choose a shorter video.'
            : 'Image is larger than 5 MB. Choose a smaller image.',
      );
    }
    final ext = filename.toLowerCase().split('.').last;
    // Magic-byte check: renamed files (exe -> .jpg/.pdf) are rejected.
    if (!_magicMatches(bytes, ext)) {
      throw const MediaException(
        'That file is not a real image, video or PDF. Please choose another file.',
      );
    }
    if (!skipExtensionCheck && !_allowedExtensions.contains(ext)) {
      throw const MediaException(
        'Only JPG, PNG, WebP or GIF images can be uploaded.',
      );
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${CloudinaryConfig.cloudName}/$resourceType/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = CloudinaryConfig.uploadPreset
      ..fields['folder'] = folder
      ..fields['public_id'] = publicId
      ..files.add(
        http.MultipartFile(
          'file',
          _progressStream(bytes, onProgress),
          bytes.length,
          filename: filename,
          contentType: resourceType == 'raw'
              ? MediaType('application', 'pdf')
              : _contentType(filename),
        ),
      );

    final client = _clientOverride ?? http.Client();
    try {
      final streamed = await client.send(request);
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode != 200) {
        throw const MediaException(
          'Upload failed. Check your connection and try again.',
        );
      }
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final url = decoded['secure_url'] as String?;
      if (url == null || url.isEmpty) {
        throw const MediaException(
          'Upload failed. Check your connection and try again.',
        );
      }
      onProgress?.call(1);
      return url;
    } on MediaException {
      rethrow;
    } catch (_) {
      throw const MediaException(
        'Upload failed. Check your connection and try again.',
      );
    } finally {
      if (_clientOverride == null) client.close();
    }
  }

  /// Yields [bytes] in chunks, reporting upload progress 0.0–1.0
  /// (capped at 0.99 until the server confirms, then 1.0 is sent).
  Stream<List<int>> _progressStream(
    Uint8List bytes,
    void Function(double progress)? onProgress,
  ) async* {
    const chunkSize = 64 * 1024;
    var sent = 0;
    while (sent < bytes.length) {
      final end = min(sent + chunkSize, bytes.length);
      yield bytes.sublist(sent, end);
      sent = end;
      if (bytes.isNotEmpty) {
        onProgress?.call(min(sent / bytes.length, 0.99));
      }
    }
  }
}
