import '../../domain/entities/chat.dart';
import '../../domain/repositories/message_repository.dart';
import '../datasources/message_firestore_datasource.dart';

class MessageRepositoryImpl implements MessageRepository {
  MessageRepositoryImpl(this._datasource);
  final MessageFirestoreDatasource _datasource;

  @override
  Stream<List<ChatThread>> watchThreads(String uid) => _datasource.watchThreads(uid);
  @override
  Stream<List<ChatMessage>> watchMessages(String chatId) => _datasource.watchMessages(chatId);
  @override
  Future<String> startChat({required String myUid, required String myName, required String otherUid, required String otherName}) =>
      _datasource.startChat(myUid: myUid, myName: myName, otherUid: otherUid, otherName: otherName);
  @override
  Future<void> sendMessage({required String chatId, required String senderId, required String text}) =>
      _datasource.sendMessage(chatId: chatId, senderId: senderId, text: text);
}
