import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/gig.dart';

/// Error with a message that is safe to show to the user.
class GigException implements Exception {
  const GigException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// All Firestore operations for gigs. Screens never call Firestore directly.
class GigRepository {
  GigRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  static const _timeout = Duration(seconds: 12);

  bool get isSignedIn => _auth.currentUser != null;

  /// users/{uid}/gigs — each user only ever touches their own records.
  CollectionReference<Map<String, dynamic>> _gigs() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const GigException('Your session has ended. Please sign in again.');
    }
    return _db.collection('users').doc(uid).collection('gigs');
  }

  // READ: real-time list, newest first.
  Stream<List<Gig>> watchMyGigs() {
    final CollectionReference<Map<String, dynamic>> col;
    try {
      col = _gigs();
    } on GigException catch (e) {
      return Stream.error(e);
    }
    return col
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Gig.fromMap(d.id, d.data())).toList());
  }

  // CREATE
  Future<void> addGig(Gig gig) => _guard(() async {
        final col = _gigs();
        await _ensureUniqueTitle(col, gig.title);
        await col.add({
          ...gig.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }).timeout(_timeout);
      });

  // UPDATE: only this document; createdAt stays unchanged.
  Future<void> updateGig(Gig gig) => _guard(() async {
        final col = _gigs();
        await _ensureUniqueTitle(col, gig.title, exceptId: gig.id);
        await col.doc(gig.id).update({
          ...gig.toMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        }).timeout(_timeout);
      });

  // DELETE
  Future<void> deleteGig(String id) => _guard(() async {
        final ref = _gigs().doc(id);
        // Reading from the server first confirms we are online and the gig exists.
        final snap = await ref.get(const GetOptions(source: Source.server)).timeout(_timeout);
        if (!snap.exists) throw const GigException('This gig no longer exists.');
        await ref.delete().timeout(_timeout);
      });

  /// Blocks two gigs with the same title (case-insensitive) for one user.
  /// Reads from the server so it fails fast and clearly when offline.
  Future<void> _ensureUniqueTitle(
    CollectionReference<Map<String, dynamic>> col,
    String title, {
    String? exceptId,
  }) async {
    final result = await col
        .where('titleLower', isEqualTo: title.trim().toLowerCase())
        .limit(2)
        .get(const GetOptions(source: Source.server))
        .timeout(_timeout);
    if (result.docs.any((d) => d.id != exceptId)) {
      throw const GigException('You already have a gig with this title. Please choose another title.');
    }
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on GigException {
      rethrow;
    } catch (e) {
      throw GigException(friendlyMessage(e));
    }
  }

  /// Converts any error into a clear, user-friendly message.
  static String friendlyMessage(Object error) {
    if (error is GigException) return error.message;
    if (error is TimeoutException) {
      return 'The connection is too slow or you are offline. Please check your internet and try again.';
    }
    if (error is FirebaseException) {
      switch (error.code) {
        case 'unavailable':
          return 'No internet connection. Please check your network and try again.';
        case 'permission-denied':
          return 'Permission denied. You can only access your own gigs. Please sign in again.';
        case 'unauthenticated':
          return 'Your session has ended. Please sign in again.';
        case 'not-found':
          return 'This gig no longer exists.';
        case 'deadline-exceeded':
          return 'The server took too long to respond. Please try again.';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}
