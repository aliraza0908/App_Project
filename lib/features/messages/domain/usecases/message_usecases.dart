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
  Stream<List<ChatMessage>> call(String chatId) => _repository.watchMessages(chatId);
}

class StartChat {
  const StartChat(this._repository);
  final MessageRepository _repository;
  Future<String> call({required String myUid, required String myName, required String otherUid, required String otherName}) =>
      _repository.startChat(myUid: myUid, myName: myName, otherUid: otherUid, otherName: otherName);
}

class SendMessage {
  const SendMessage(this._repository);
  final MessageRepository _repository;
  Future<void> call({required String chatId, required String senderId, required String text}) =>
      _repository.sendMessage(chatId: chatId, senderId: senderId, text: text);
}
