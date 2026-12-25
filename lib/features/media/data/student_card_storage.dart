import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../domain/media_repository.dart';

/// Private student-card storage.
///
/// Cards are identity documents, so they never go to the public
/// Cloudinary host and Firestore never stores a download URL for
/// them — only the object path `student-cards/{uid}/card.<ext>`.
/// storage.rules lets only the owner and an admin read the object,
/// and the admin UI loads the bytes through the authenticated
/// Storage SDK ([StudentCardStorage.loadBytes]), so no public or
/// guessable URL for a card exists anywhere.
class StudentCardPath {
  const StudentCardPath._();

  static const maxBytes = 5 * 1024 * 1024;
  static const allowedExtensions = {'jpg', 'jpeg', 'png', 'webp', 'gif'};

  /// Normalized extension for [filename], or null when unsupported.
  static String? extensionOf(String filename) {
    final parts = filename.toLowerCase().split('.');
    if (parts.length < 2) return null;
    final ext = parts.last;
    return allowedExtensions.contains(ext) ? ext : null;
  }

  /// The one canonical object path for [uid]'s card.
  static String forUser(String uid, String filename) {
    final ext = extensionOf(filename);
    if (ext == null) {
      throw const MediaException(
        'Only JPG, PNG, WebP or GIF images can be uploaded.',
      );
    }
    return 'student-cards/$uid/card.$ext';
  }

  /// True only for the canonical path of exactly this user — the
  /// same check firestore.rules applies to `studentCardPath`.
  static bool isValidFor(String uid, String path) {
    if (uid.isEmpty) return false;
    final prefix = 'student-cards/$uid/card.';
    if (!path.startsWith(prefix)) return false;
    return allowedExtensions.contains(path.substring(prefix.length));
  }

  static String contentType(String path) =>
      switch (path.toLowerCase().split('.').last) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        'gif' => 'image/gif',
        _ => 'image/jpeg',
      };

  /// Magic-byte check so a renamed non-image is rejected before it
  /// reaches Storage (storage.rules checks content type + size).
  static bool magicMatches(Uint8List b, String ext) {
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
      _ => false,
    };
  }

  /// Validates size/type and returns the canonical path to upload to.
  static String validate(String uid, Uint8List bytes, String filename) {
    if (bytes.length > maxBytes) {
      throw const MediaException(
        'Student card image is larger than 5 MB. Choose a smaller image.',
      );
    }
    final path = forUser(uid, filename);
    if (!magicMatches(bytes, path.split('.').last)) {
      throw const MediaException(
        'That file is not a real image. Please choose another file.',
      );
    }
    return path;
  }
}

/// Firebase Storage access for student cards. The [FirebaseStorage]
/// instance is resolved lazily so constructing this never touches
/// Firebase (unit tests, first frame).
class StudentCardStorage {
  StudentCardStorage({FirebaseStorage? storage}) : _storageOverride = storage;

  final FirebaseStorage? _storageOverride;
  FirebaseStorage get _storage => _storageOverride ?? FirebaseStorage.instance;

  /// Signed-in uid straight from Auth — right after sign-up the
  /// store's auth listener may not have fired yet, but the account
  /// (and its profile document) already exists.
  static String? currentUid() {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  /// Uploads [bytes] to the owner's private card path and returns
  /// that path (never a URL).
  Future<String> upload(String uid, Uint8List bytes, String filename) async {
    final path = StudentCardPath.validate(uid, bytes, filename);
    await _storage
        .ref(path)
        .putData(
          bytes,
          SettableMetadata(contentType: StudentCardPath.contentType(path)),
        );
    return path;
  }

  /// Authenticated byte load for the admin review UI. No download
  /// URL is minted, so nothing shareable is created.
  Future<Uint8List?> loadBytes(String path) =>
      _storage.ref(path).getData(StudentCardPath.maxBytes);

  /// Best-effort delete of one card object; a missing object is
  /// already the desired end state.
  Future<void> delete(String path) async {
    if (path.isEmpty) return;
    try {
      await _storage.ref(path).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
  }

  /// Deletes every card object under `student-cards/{uid}/`
  /// (withdraw / account deletion), whatever extension was used.
  /// Best-effort per object so one failure cannot trap the flow.
  Future<void> deleteAllFor(String uid) async {
    try {
      final listing = await _storage.ref('student-cards/$uid').listAll();
      for (final item in listing.items) {
        try {
          await item.delete();
        } catch (_) {}
      }
    } catch (_) {
      // No bucket/object yet — nothing to clean up.
    }
  }
}
