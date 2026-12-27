import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../ai/smart_helper.dart';
import '../../domain/entities/chat.dart';
import '../models/message_model.dart';

/// Datasource: chats/{chatId} with participantIds, messages
/// subcollection. Rules allow only participants to read/write, and
/// additionally deny sends while a block is in place.
///
/// Thread document carries the denormalized inbox state:
/// lastMessage/lastSenderId/lastMessageId, unreadCounts per uid,
/// and blockedBy. Message documents carry readBy/seenAt receipts
/// and the soft-delete flag.
class MessageFirestoreDatasource {
  MessageFirestoreDatasource({FirebaseFirestore? firestore})
    : _dbOverride = firestore;
  final FirebaseFirestore? _dbOverride;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection('chats');
  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  Stream<List<ChatThread>> watchThreads(String uid) {
    return _chats.where('participantIds', arrayContains: uid).snapshots().map((
      snap,
    ) {
      final list = snap.docs
          .map((d) => ChatThreadModel.fromMap(d.id, d.data()))
          .toList();
      // Sorting by recency is a full-order need, so List.sort is the
      // right tool here (top-K would drop threads the inbox shows).
      list.sort(
        (a, b) =>
            (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)),
      );
      return list;
    });
  }

  Stream<List<ChatMessage>> watchMessages(String chatId) {
    return _chats
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ChatMessageModel.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  List<String> _blockedUsersOf(Map<String, dynamic>? profile) =>
      List<String>.from(profile?['blockedUsers'] as List? ?? const []);

  /// Throws a friendly StateError when a block exists in either
  /// direction. Checked client-side for a clear message; the same
  /// condition is enforced again in firestore.rules.
  void _assertNotBlocked({
    required String myUid,
    required String otherUid,
    required List<String> myBlockedUsers,
    required List<String> theirBlockedUsers,
    List<String> threadBlockedBy = const [],
  }) {
    if (threadBlockedBy.isNotEmpty ||
        myBlockedUsers.contains(otherUid) ||
        theirBlockedUsers.contains(myUid)) {
      throw StateError(
        'blocked: messaging is blocked between you and this person.',
      );
    }
  }

  Future<String> startChat({
    required String myUid,
    required String myName,
    required String otherUid,
    required String otherName,
  }) async {
    // Deterministic id: the same pair always maps to the same
    // thread, so duplicate conversations cannot be created.
    final chatId = chatIdFor(myUid, otherUid);
    final ids = [myUid, otherUid]..sort();

    DocumentSnapshot<Map<String, dynamic>>? existing;
    try {
      existing = await _chats.doc(chatId).get();
    } on FirebaseException catch (e) {
      // Rules deny reading a chat that does not exist yet.
      if (e.code != 'permission-denied') rethrow;
    }
    final myProfile = await _users.doc(myUid).get();
    final theirProfile = await _users.doc(otherUid).get();
    _assertNotBlocked(
      myUid: myUid,
      otherUid: otherUid,
      myBlockedUsers: _blockedUsersOf(myProfile.data()),
      theirBlockedUsers: _blockedUsersOf(theirProfile.data()),
      threadBlockedBy: List<String>.from(
        existing?.data()?['blockedBy'] as List? ?? const [],
      ),
    );

    await _chats.doc(chatId).set({
      'participantIds': ids,
      'participantNames': {myUid: myName, otherUid: otherName},
      if (!(existing?.exists ?? false)) 'unreadCounts': {myUid: 0, otherUid: 0},
      if (!(existing?.exists ?? false)) 'blockedBy': <String>[],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return chatId;
  }

  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String text,
    String? attachmentUrl,
    String? attachmentName,
    String? attachmentType,
    int? attachmentSize,
  }) async {
    final hasAttachment =
        attachmentUrl != null && attachmentUrl.isNotEmpty;
    if (hasAttachment) {
      if (!attachmentUrl.startsWith('https://res.cloudinary.com/')) {
        throw ArgumentError('Invalid attachment.');
      }
      if (attachmentType != 'pdf' && attachmentType != 'image') {
        throw ArgumentError('Only PDF or photo attachments are allowed.');
      }
      final maxSize = attachmentType == 'pdf'
          ? 10 * 1024 * 1024 : 5 * 1024 * 1024;
      if ((attachmentSize ?? 0) > maxSize) {
        throw ArgumentError('Attachment is too large.');
      }
    }
    // Input validation first: nothing invalid reaches Firestore.
    // A caption is optional when an attachment carries the message.
    final check = SmartHelper.validateMessage(
        text.trim().isEmpty && hasAttachment ? 'Attachment' : text);
    if (!check.isValid) throw ArgumentError(check.error);
    final clean = text.trim().isEmpty && hasAttachment
        ? '' : check.cleaned;
    final preview = clean.isNotEmpty
        ? clean
        : 'Attachment: ${attachmentName ?? 'file'}';

    final chatRef = _chats.doc(chatId);
    final messageRef = chatRef.collection('messages').doc();
    await _db.runTransaction((tx) async {
      final chatSnap = await tx.get(chatRef);
      final chat = chatSnap.data();
      if (chat == null) {
        throw StateError('This conversation no longer exists.');
      }
      final participants = List<String>.from(
        chat['participantIds'] as List? ?? const [],
      );
      if (!participants.contains(senderId)) {
        throw StateError('You are not part of this conversation.');
      }
      final otherUid =
          participants.where((p) => p != senderId).firstOrNull ?? '';
      final myProfile = await tx.get(_users.doc(senderId));
      final theirProfile = otherUid.isEmpty
          ? null
          : await tx.get(_users.doc(otherUid));
      _assertNotBlocked(
        myUid: senderId,
        otherUid: otherUid,
        myBlockedUsers: _blockedUsersOf(myProfile.data()),
        theirBlockedUsers: _blockedUsersOf(theirProfile?.data()),
        threadBlockedBy: List<String>.from(
          chat['blockedBy'] as List? ?? const [],
        ),
      );

      tx.set(messageRef, {
        'senderId': senderId,
        'text': clean,
        'attachmentUrl': attachmentUrl,
        'attachmentName': attachmentName,
        'attachmentType': attachmentType,
        'attachmentSize': attachmentSize,
        'createdAt': FieldValue.serverTimestamp(),
        'readBy': [senderId],
        'seenAt': null,
        'deleted': false,
      });
      // Exact unread count for the recipient, updated atomically
      // with the message so the inbox badge can never drift.
      final counts = (chat['unreadCounts'] as Map? ?? const {}).map(
        (k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0),
      );
      if (otherUid.isNotEmpty) {
        counts[otherUid] = (counts[otherUid] ?? 0) + 1;
      }
      tx.set(chatRef, {
        'lastMessage': preview,
        'lastSenderId': senderId,
        'lastMessageId': messageRef.id,
        'unreadCounts': counts,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  /// Typing presence: stamps typing.{uid}; clearing deletes the
  /// key. The reader side expires it after a few seconds anyway.
  Future<void> setTyping({
    required String chatId,
    required String uid,
    required bool typing,
  }) => _chats.doc(chatId).update({
    'typing.$uid': typing
        ? FieldValue.serverTimestamp()
        : FieldValue.delete(),
  });

  Future<void> markThreadRead({
    required String chatId,
    required String uid,
  }) async {
    final messagesRef = _chats.doc(chatId).collection('messages');
    final snap = await messagesRef.get();
    final unread = snap.docs.where((d) {
      final data = d.data();
      final readBy = List<String>.from(data['readBy'] as List? ?? const []);
      return data['senderId'] != uid && !readBy.contains(uid);
    }).toList();

    // Batched receipt writes (Firestore caps a batch at 500 ops).
    for (var i = 0; i < unread.length; i += 400) {
      final batch = _db.batch();
      for (final doc in unread.skip(i).take(400)) {
        batch.update(doc.reference, {
          'readBy': FieldValue.arrayUnion([uid]),
          'seenAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }

    // Reconcile the badge with reality: recount anything that
    // arrived while we were marking, instead of blindly zeroing.
    final after = await messagesRef.get();
    final remaining = after.docs.where((d) {
      final data = d.data();
      final readBy = List<String>.from(data['readBy'] as List? ?? const []);
      return data['senderId'] != uid && !readBy.contains(uid);
    }).length;

    final chatRef = _chats.doc(chatId);
    await _db.runTransaction((tx) async {
      final chatSnap = await tx.get(chatRef);
      final chat = chatSnap.data();
      if (chat == null) return;
      final counts = (chat['unreadCounts'] as Map? ?? const {}).map(
        (k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0),
      );
      if (counts[uid] == remaining) return;
      counts[uid] = remaining;
      tx.set(chatRef, {'unreadCounts': counts}, SetOptions(merge: true));
    });
  }

  Future<void> deleteMessage({
    required String chatId,
    required String messageId,
    required String senderId,
  }) async {
    final chatRef = _chats.doc(chatId);
    final messageRef = chatRef.collection('messages').doc(messageId);
    await _db.runTransaction((tx) async {
      final messageSnap = await tx.get(messageRef);
      final message = messageSnap.data();
      if (message == null) {
        throw StateError('That message no longer exists.');
      }
      if (message['senderId'] != senderId) {
        throw StateError('You can only delete your own messages.');
      }
      if (message['deleted'] == true) return;
      final chatSnap = await tx.get(chatRef);
      // Soft delete: keep the document (ordering + receipts), wipe
      // the text for both sides.
      tx.update(messageRef, {
        'text': 'Message deleted',
        'deleted': true,
        'deletedAt': FieldValue.serverTimestamp(),
      });
      if (chatSnap.data()?['lastMessageId'] == messageId) {
        tx.set(chatRef, {
          'lastMessage': 'Message deleted',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    });
  }

  Future<void> setBlocked({
    required String myUid,
    required String otherUid,
    required bool blocked,
    String? chatId,
  }) async {
    if (myUid == otherUid) {
      throw ArgumentError('You cannot block yourself.');
    }
    final effectiveChatId = chatId ?? chatIdFor(myUid, otherUid);
    final chatSnap = await _chats.doc(effectiveChatId).get();

    final batch = _db.batch();
    // blockedUsers on my profile: the list firestore.rules checks
    // before allowing the other person to message me.
    batch.set(_users.doc(myUid), {
      'blockedUsers': blocked
          ? FieldValue.arrayUnion([otherUid])
          : FieldValue.arrayRemove([otherUid]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    // Private relation flag the discovery screens already read.
    batch.set(_users.doc(myUid).collection('relations').doc(otherUid), {
      'blocked': blocked,
    }, SetOptions(merge: true));
    // Thread-level flag so both inboxes show the blocked state.
    // Only when the thread exists — never create a partial chat doc.
    if (chatSnap.exists) {
      batch.set(_chats.doc(effectiveChatId), {
        'blockedBy': blocked
            ? FieldValue.arrayUnion([myUid])
            : FieldValue.arrayRemove([myUid]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    await batch.commit();
  }
}
