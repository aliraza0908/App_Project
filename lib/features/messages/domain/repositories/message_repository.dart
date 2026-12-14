import '../entities/chat.dart';

/// Repository interface (domain layer) for messages.
abstract class MessageRepository {
  Stream<List<ChatThread>> watchThreads(String uid);
  Stream<List<ChatMessage>> watchMessages(String chatId);

  /// Creates (or reuses) the 1-to-1 thread with [otherUid]; returns its id.
  Future<String> startChat({required String myUid, required String myName, required String otherUid, required String otherName});
  Future<void> sendMessage({required String chatId, required String senderId, required String text});
}
