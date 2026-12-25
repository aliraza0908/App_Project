import '../entities/chat.dart';

/// Repository interface (domain layer) for messages.
abstract class MessageRepository {
  Stream<List<ChatThread>> watchThreads(String uid);
  Stream<List<ChatMessage>> watchMessages(String chatId);

  /// Creates (or reuses) the 1-to-1 thread with [otherUid]; returns
  /// its deterministic id. Throws when either side has blocked the
  /// other, so a blocked person cannot reopen the conversation.
  Future<String> startChat({
    required String myUid,
    required String myName,
    required String otherUid,
    required String otherName,
  });

  /// Sends after validation + block checks; increments the other
  /// participant's unread count in the same transaction.
  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String text,
    String? attachmentUrl,
    String? attachmentName,
    String? attachmentType,
    int? attachmentSize,
  });

  /// Marks every incoming message read by [uid] (readBy + seenAt)
  /// and zeroes that person's unread count for the thread.
  Future<void> markThreadRead({required String chatId, required String uid});

  /// Soft-deletes one of my own messages ("Message deleted").
  Future<void> deleteMessage({
    required String chatId,
    required String messageId,
    required String senderId,
  });

  /// Sets/clears my typing timestamp on the thread. Best-effort:
  /// the indicator expires on its own after a few seconds.
  Future<void> setTyping({
    required String chatId,
    required String uid,
    required bool typing,
  });

  /// Blocks/unblocks [otherUid]: writes users/{myUid}.blockedUsers,
  /// the private relation flag, and the thread's blockedBy list.
  Future<void> setBlocked({
    required String myUid,
    required String otherUid,
    required bool blocked,
    String? chatId,
  });
}
