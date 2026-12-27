/// Domain entities for messaging: a thread and one message inside it.
///
/// Duplicate-conversation prevention: a 1-to-1 thread id is
/// DETERMINISTIC — both uids sorted and joined — so the same pair
/// always maps to the same document no matter who starts the chat
/// or how many times they tap "Message". No query-then-create race.
String chatIdFor(String uidA, String uidB) {
  if (uidA.isEmpty || uidB.isEmpty) {
    throw ArgumentError('Both user ids are required to open a chat.');
  }
  if (uidA == uidB) {
    throw ArgumentError('You cannot start a conversation with yourself.');
  }
  final ids = [uidA, uidB]..sort();
  return ids.join('_');
}

class ChatThread {
  const ChatThread({
    required this.id,
    required this.participantIds,
    required this.participantNames,
    this.lastMessage = '',
    this.lastSenderId,
    this.lastMessageId,
    this.unreadCounts = const {},
    this.blockedBy = const [],
    this.typing = const {},
    this.updatedAt,
  });
  final String id;
  final List<String> participantIds;
  final Map<String, String> participantNames;
  final String lastMessage;
  final String? lastSenderId;
  final String? lastMessageId;

  /// uid -> number of messages that person has not read yet.
  /// Maintained transactionally on send / mark-read so the inbox
  /// badge is exact, not estimated from lastMessage.
  final Map<String, int> unreadCounts;

  /// Uids who blocked this conversation. While non-empty, neither
  /// side can send (enforced in the datasource AND firestore.rules).
  final List<String> blockedBy;

  /// uid -> last keystroke time. A participant counts as typing
  /// only while their timestamp is fresh (see [otherTyping]), so a
  /// crashed app never leaves a stuck "typing…" behind.
  final Map<String, DateTime> typing;
  final DateTime? updatedAt;

  /// True when the other participant typed within [window].
  bool otherTyping(
    String myUid, {
    DateTime? now,
    Duration window = const Duration(seconds: 6),
  }) {
    final at = typing[otherUid(myUid)];
    if (at == null) return false;
    return (now ?? DateTime.now()).difference(at) <= window;
  }

  int unreadFor(String uid) => unreadCounts[uid] ?? 0;
  bool get isBlocked => blockedBy.isNotEmpty;
  bool blockedByMe(String uid) => blockedBy.contains(uid);

  String otherUid(String myUid) =>
      participantIds.where((p) => p != myUid).firstOrNull ?? '';

  String otherName(String myUid) {
    for (final entry in participantNames.entries) {
      if (entry.key != myUid) return entry.value;
    }
    return 'Conversation';
  }
}

class ChatMessage {
  const ChatMessage({
    this.id = '',
    required this.senderId,
    required this.text,
    this.createdAt,
    this.readBy = const [],
    this.seenAt,
    this.deleted = false,
    this.deletedAt,
    this.attachmentUrl,
    this.attachmentName,
    this.attachmentType,
    this.attachmentSize,
  });
  final String id;
  final String senderId;
  final String text;
  final DateTime? createdAt;

  /// Read receipt: uids who have seen this message. The sender is
  /// included from creation; the other participant is added (with
  /// [seenAt]) when they open the thread.
  final List<String> readBy;
  final DateTime? seenAt;

  /// Soft delete: the document stays so ordering/receipts survive,
  /// but [text] becomes "Message deleted" for both sides.
  final bool deleted;
  final DateTime? deletedAt;
  final String? attachmentUrl, attachmentName, attachmentType;
  final int? attachmentSize;

  bool isReadBy(String uid) => readBy.contains(uid);

  /// True when the other participant has seen my message.
  bool seenByOther(String myUid) => readBy.any((uid) => uid != myUid);
}
