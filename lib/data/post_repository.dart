import 'package:cloud_firestore/cloud_firestore.dart';
import 'firestore_base.dart';

/// posts/{id} — signed-in users read; only the author writes.
class PostRepository extends FirestoreRepository {
  CollectionReference<Map<String, dynamic>> get _col => db.collection('posts');

  Stream<List<Map<String, dynamic>>> watchPosts() => _col
      .limit(100)
      .snapshots()
      .map((snap) => sortedByCreatedDesc(snap.docs.map(withId).toList()));

  Future<String> createPost({
    required String authorId,
    required String authorName,
    required String text,
    required String kind,
    String? mediaName,
    String? mediaUrl,
    String? repostOf,
    String? originalAuthor,
    String authorRole = '',
    String audience = 'anyone',
    DateTime? scheduledAt,
    List<String> pollOptions = const [],
    DateTime? eventAt,
    String eventLocation = '',
  }) async {
    final ref = await _col.add({
      'authorId': authorId,
      'authorName': authorName,
      // Role at publish time so the feed can filter Students/Clients
      // without joining profiles; older posts simply lack it.
      'authorRole': authorRole,
      'text': text,
      'kind': kind,
      'likes': 0,
      'likedBy': <String>[],
      'comments': <Map<String, dynamic>>[],
      'mediaName': mediaName,
      'mediaUrl': mediaUrl,
      'reposts': 0,
      'impressions': 0,
      'audience': audience,
      'scheduledAt': scheduledAt == null
          ? null
          : Timestamp.fromDate(scheduledAt),
      'pollOptions': pollOptions,
      'pollVotes': <String, int>{},
      'reactions': <String, String>{},
      'eventAt': eventAt == null ? null : Timestamp.fromDate(eventAt),
      'eventLocation': eventLocation,
      'repostOf': repostOf,
      'originalAuthor': originalAuthor,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> deletePost(String id) => _col.doc(id).delete();

  /// Author edits own post (firestore.rules: only the author may
  /// change text/kind). editedAt marks it as edited in the feed;
  /// likes/comments/media are untouched.
  Future<void> updatePost(
    String id, {
    required String text,
    required String kind,
  }) => _col.doc(id).update({
    'text': text,
    'kind': kind,
    'editedAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  Future<void> setLiked(String id, String uid, bool liked) =>
      _col.doc(id).update({
        'likedBy': liked
            ? FieldValue.arrayUnion([uid])
            : FieldValue.arrayRemove([uid]),
        'likes': FieldValue.increment(liked ? 1 : -1),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> addComment(
    String id,
    String authorName,
    String text, {
    String? authorId,
    String? authorPhoto,
  }) => _col.doc(id).update({
    'comments': FieldValue.arrayUnion([
      {
        'author': authorName,
        'text': text,
        'authorId': authorId,
        'authorPhoto': authorPhoto,
      },
    ]),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  /// My reaction type on a post (null removes it). Rules only
  /// allow changing my own key in the reactions map.
  Future<void> setReaction(String id, String uid, String? type) =>
      _col.doc(id).update({
        'reactions.$uid': type ?? FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// My poll vote (option index). Rules only allow my own key.
  Future<void> setPollVote(String id, String uid, int optionIndex) =>
      _col.doc(id).update({
        'pollVotes.$uid': optionIndex,
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
