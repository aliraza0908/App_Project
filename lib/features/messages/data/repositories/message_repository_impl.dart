import '../../domain/entities/chat.dart';
import '../../domain/repositories/message_repository.dart';
import '../datasources/message_firestore_datasource.dart';

class MessageRepositoryImpl implements MessageRepository {
  MessageRepositoryImpl(this._datasource);
  final MessageFirestoreDatasource _datasource;

  @override
  Stream<List<ChatThread>> watchThreads(String uid) =>
      _datasource.watchThreads(uid);
  @override
  Stream<List<ChatMessage>> watchMessages(String chatId) =>
      _datasource.watchMessages(chatId);
  @override
  Future<String> startChat({
    required String myUid,
    required String myName,
    required String otherUid,
    required String otherName,
  }) => _datasource.startChat(
    myUid: myUid,
    myName: myName,
    otherUid: otherUid,
    otherName: otherName,
  );
  @override
  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String text,
    String? attachmentUrl,
    String? attachmentName,
    String? attachmentType,
    int? attachmentSize,
  }) => _datasource.sendMessage(
    chatId: chatId,
    senderId: senderId,
    text: text,
    attachmentUrl: attachmentUrl,
    attachmentName: attachmentName,
    attachmentType: attachmentType,
    attachmentSize: attachmentSize,
  );
  @override
  Future<void> markThreadRead({required String chatId, required String uid}) =>
      _datasource.markThreadRead(chatId: chatId, uid: uid);
  @override
  Future<void> deleteMessage({
    required String chatId,
    required String messageId,
    required String senderId,
  }) => _datasource.deleteMessage(
    chatId: chatId,
    messageId: messageId,
    senderId: senderId,
  );
  @override
  Future<void> setTyping({
    required String chatId,
    required String uid,
    required bool typing,
  }) => _datasource.setTyping(chatId: chatId, uid: uid, typing: typing);
  @override
  Future<void> setBlocked({
    required String myUid,
    required String otherUid,
    required bool blocked,
    String? chatId,
  }) => _datasource.setBlocked(
    myUid: myUid,
    otherUid: otherUid,
    blocked: blocked,
    chatId: chatId,
  );
}
