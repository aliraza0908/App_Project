import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_base.dart';
import 'follower_throttle.dart';

/// users/{uid}/notifications/{id} — owner only.
class NotificationRepository extends FirestoreRepository {
  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      db.collection('users').doc(uid).collection('notifications');

  Stream<List<Map<String, dynamic>>> watchNotifications(String uid) =>
      _col(uid).limit(100).snapshots().map((snap) => sortedByCreatedDesc(
          snap.docs.map(withId).where((d) => d['read'] != true).toList()));

  Future<void> add(String uid, String title,
          {String route = '/notifications', String? actorId,
           String? actorName, String? actorPhoto, String? type}) =>
      _col(uid).add({
        'title': title,
        'route': route,
        'actorId': actorId,
        'actorName': actorName,
        'actorPhoto': actorPhoto,
        'type': ?type,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

  /// Claims today's follower-notification slots for [authorId]:
  /// returns the followers who may be notified now (not muted,
  /// under FollowerThrottle.maxPerDay today) and records this
  /// notification against each of them, atomically.
  ///
  /// Counts live in the author's private counter document
  /// (users/{author}/private/follower_notification_counters —
  /// owner-only in firestore.rules), one doc whose counts reset
  /// when the calendar day rolls over. The transaction stops two
  /// devices spending the same last slot.
  Future<List<String>> claimFollowerNotificationSlots({
    required String authorId,
    required Iterable<String> followerIds,
    required Set<String> mutedFollowerIds,
    DateTime? now,
  }) async {
    final ref = db
        .collection('users')
        .doc(authorId)
        .collection('private')
        .doc('follower_notification_counters');
    final today = FollowerThrottle.dayKey(now ?? DateTime.now());
    return db.runTransaction<List<String>>((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data() ?? const <String, dynamic>{};
      final counts = <String, int>{
        if (data['day'] == today && data['counts'] is Map)
          for (final e in (data['counts'] as Map).entries)
            '${e.key}': (e.value as num?)?.toInt() ?? 0,
      };
      final allowed = FollowerThrottle.allowed(
        authorId: authorId,
        followerIds: followerIds,
        mutedFollowerIds: mutedFollowerIds,
        countsToday: counts,
      );
      if (allowed.isNotEmpty) {
        tx.set(ref, {
          'day': today,
          'counts': FollowerThrottle.incremented(counts, allowed),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      return allowed;
    });
  }

  Future<void> markAllRead(String uid) async {
    final snap = await _col(uid).where('read', isEqualTo: false).get();
    final batch = db.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'read': true});
    }
    await batch.commit();
  }
}
