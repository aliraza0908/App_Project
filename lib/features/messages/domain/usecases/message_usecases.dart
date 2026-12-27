import '../entities/chat.dart';
import '../repositories/message_repository.dart';

class WatchThreads {
  const WatchThreads(this._repository);
  final MessageRepository _repository;
  Stream<List<ChatThread>> call(String uid) => _repository.watchThreads(uid);
}

class WatchMessages {
  const WatchMessages(this._repository);
  final MessageRepository _repository;
  Stream<List<ChatMessage>> call(String chatId) =>
      _repository.watchMessages(chatId);
}

class StartChat {
  const StartChat(this._repository);
  final MessageRepository _repository;
  Future<String> call({
    required String myUid,
    required String myName,
    required String otherUid,
    required String otherName,
  }) => _repository.startChat(
    myUid: myUid,
    myName: myName,
    otherUid: otherUid,
    otherName: otherName,
  );
}

class SendMessage {
  const SendMessage(this._repository);
  final MessageRepository _repository;
  Future<void> call({
    required String chatId,
    required String senderId,
    required String text,
    String? attachmentUrl,
    String? attachmentName,
    String? attachmentType,
    int? attachmentSize,
  }) => _repository.sendMessage(
    chatId: chatId,
    senderId: senderId,
    text: text,
    attachmentUrl: attachmentUrl,
    attachmentName: attachmentName,
    attachmentType: attachmentType,
    attachmentSize: attachmentSize,
  );
}

class MarkThreadRead {
  const MarkThreadRead(this._repository);
  final MessageRepository _repository;
  Future<void> call({required String chatId, required String uid}) =>
      _repository.markThreadRead(chatId: chatId, uid: uid);
}

class DeleteMessage {
  const DeleteMessage(this._repository);
  final MessageRepository _repository;
  Future<void> call({
    required String chatId,
    required String messageId,
    required String senderId,
  }) => _repository.deleteMessage(
    chatId: chatId,
    messageId: messageId,
    senderId: senderId,
  );
}

class SetTyping {
  const SetTyping(this._repository);
  final MessageRepository _repository;
  Future<void> call({
    required String chatId,
    required String uid,
    required bool typing,
  }) => _repository.setTyping(chatId: chatId, uid: uid, typing: typing);
}

class SetBlocked {
  const SetBlocked(this._repository);
  final MessageRepository _repository;
  Future<void> call({
    required String myUid,
    required String otherUid,
    required bool blocked,
    String? chatId,
  }) => _repository.setBlocked(
    myUid: myUid,
    otherUid: otherUid,
    blocked: blocked,
    chatId: chatId,
  );
}
