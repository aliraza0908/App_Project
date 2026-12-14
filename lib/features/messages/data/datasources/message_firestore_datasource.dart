import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/chat.dart';
import '../models/message_model.dart';

/// Datasource: chats/{chatId} with participantIds, messages subcollection.
/// Rules allow only participants to read/write.
class MessageFirestoreDatasource {
  MessageFirestoreDatasource({FirebaseFirestore? firestore}) : _dbOverride = firestore;
  final FirebaseFirestore? _dbOverride;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _chats => _db.collection('chats');

  Stream<List<ChatThread>> watchThreads(String uid) {
    return _chats.where('participantIds', arrayContains: uid).snapshots().map((snap) {
      final list = snap.docs.map((d) => ChatThreadModel.fromMap(d.id, d.data())).toList();
      list.sort((a, b) => (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)));
      return list;
    });
  }

  Stream<List<ChatMessage>> watchMessages(String chatId) {
    return _chats
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots()
        .map((snap) => snap.docs.map((d) => ChatMessageModel.fromMap(d.id, d.data())).toList());
  }

  Future<String> startChat({required String myUid, required String myName, required String otherUid, required String otherName}) async {
    // Deterministic id: the same pair always maps to the same thread.
    final ids = [myUid, otherUid]..sort();
    final chatId = ids.join('_');
    await _chats.doc(chatId).set({
      'participantIds': ids,
      'participantNames': {myUid: myName, otherUid: otherName},
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return chatId;
  }

  Future<void> sendMessage({required String chatId, required String senderId, required String text}) async {
    final batch = _db.batch();
    batch.set(_chats.doc(chatId).collection('messages').doc(), {
      'senderId': senderId,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(_chats.doc(chatId), {
      'lastMessage': text,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
  }
}
