/// Follower-notification throttle + mute filtering (pure logic).
///
/// A company author may notify each follower at most
/// [FollowerThrottle.maxPerDay] times per calendar day, and a
/// follower who muted the author (follows doc `muted: true`) gets
/// none. The counts live in the author's private counter document
/// (`users/{author}/private/follower_notification_counters`, owner
/// only in firestore.rules), claimed inside a transaction by
/// NotificationRepository so two devices cannot both spend the
/// last slot.
class FollowerThrottle {
  const FollowerThrottle._();

  static const maxPerDay = 3;

  /// Local calendar day key, e.g. `2026-12-25`.
  static String dayKey(DateTime now) =>
      '${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';

  /// Followers who may still be notified today: not the author,
  /// not muted, and under the daily cap. Order is preserved.
  static List<String> allowed({
    required String authorId,
    required Iterable<String> followerIds,
    required Set<String> mutedFollowerIds,
    required Map<String, int> countsToday,
  }) => [
    for (final id in followerIds)
      if (id.isNotEmpty &&
          id != authorId &&
          !mutedFollowerIds.contains(id) &&
          (countsToday[id] ?? 0) < maxPerDay)
        id,
  ];

  /// Counts after notifying [notified] once each.
  static Map<String, int> incremented(
    Map<String, int> countsToday,
    Iterable<String> notified,
  ) {
    final next = {...countsToday};
    for (final id in notified) {
      next[id] = (next[id] ?? 0) + 1;
    }
    return next;
  }
}
