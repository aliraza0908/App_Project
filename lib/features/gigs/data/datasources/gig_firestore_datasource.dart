import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/entities/gig.dart';
import '../models/gig_model.dart';

/// Datasource (data layer): all Firestore access for gigs.
/// Own gigs live at users/{uid}/gigs/{gigId}; a public mirror at
/// gigs/{gigId} powers discovery for other signed-in users.
class GigFirestoreDatasource {
  GigFirestoreDatasource({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _dbOverride = firestore,
        _authOverride = auth;
  final FirebaseFirestore? _dbOverride;
  final FirebaseAuth? _authOverride;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  static const _timeout = Duration(seconds: 12);

  bool get isSignedIn {
    try {
      return _auth.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const GigException('Your session has ended. Please sign in again.');
    }
    return uid;
  }

  CollectionReference<Map<String, dynamic>> _myGigs() =>
      _db.collection('users').doc(_uid).collection('gigs');

  Stream<List<Gig>> watchMyGigs() {
    final CollectionReference<Map<String, dynamic>> col;
    try {
      col = _myGigs();
    } on GigException catch (e) {
      return Stream.error(e);
    }
    return col
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => GigModel.fromMap(d.id, d.data())).toList());
  }

  Stream<List<Gig>> watchPublicGigs() {
    return _db.collection('gigs').limit(100).snapshots().map((snap) {
      final gigs = snap.docs
          .map((d) => GigModel.fromMap(d.id, d.data()))
          .where((g) => g.isActive)
          .toList();
      gigs.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return gigs;
    });
  }

  Future<void> addGig(Gig gig) => _guard(() async {
        final col = _myGigs();
        await _ensureUniqueTitle(col, gig.title);
        final model = GigModel.fromEntity(gig);
        final ref = col.doc();
        final batch = _db.batch();
        batch.set(ref, {
          ...model.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        batch.set(_db.collection('gigs').doc(ref.id), {
          ...model.toPublicMap(_uid, _auth.currentUser?.displayName ?? ''),
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        await batch.commit().timeout(_timeout);
      });

  Future<void> updateGig(Gig gig) => _guard(() async {
        final col = _myGigs();
        await _ensureUniqueTitle(col, gig.title, exceptId: gig.id);
        final model = GigModel.fromEntity(gig);
        final batch = _db.batch();
        batch.update(col.doc(gig.id), {
          ...model.toMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        // set+merge so gigs created before the public mirror existed
        // still appear in discovery after their first edit.
        batch.set(
          _db.collection('gigs').doc(gig.id),
          {
            ...model.toPublicMap(_uid, _auth.currentUser?.displayName ?? ''),
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
        await batch.commit().timeout(_timeout);
      });

  Future<void> deleteGig(String id) => _guard(() async {
        final ref = _myGigs().doc(id);
        // Reading from the server first confirms we are online and the gig exists.
        final snap = await ref.get(const GetOptions(source: Source.server)).timeout(_timeout);
        if (!snap.exists) throw const GigException('This gig no longer exists.');
        final batch = _db.batch();
        batch.delete(ref);
        batch.delete(_db.collection('gigs').doc(id));
        await batch.commit().timeout(_timeout);
      });

  /// Blocks two gigs with the same title (case-insensitive) for one user.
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
