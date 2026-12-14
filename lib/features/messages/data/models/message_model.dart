import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/chat.dart';

/// Data models (DTOs) for chats/{id} and chats/{id}/messages/{id}.
class ChatThreadModel extends ChatThread {
  const ChatThreadModel({required super.id, required super.participantIds, required super.participantNames, super.lastMessage, super.updatedAt});

  factory ChatThreadModel.fromMap(String id, Map<String, dynamic> map) => ChatThreadModel(
        id: id,
        participantIds: List<String>.from(map['participantIds'] as List? ?? const []),
        participantNames: (map['participantNames'] as Map? ?? const {})
            .map((k, v) => MapEntry(k.toString(), v.toString())),
        lastMessage: map['lastMessage'] as String? ?? '',
        updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
      );
}

class ChatMessageModel extends ChatMessage {
  const ChatMessageModel({super.id, required super.senderId, required super.text, super.createdAt});

  Map<String, dynamic> toMap() => {'senderId': senderId, 'text': text};

  factory ChatMessageModel.fromMap(String id, Map<String, dynamic> map) => ChatMessageModel(
        id: id,
        senderId: map['senderId'] as String? ?? '',
        text: map['text'] as String? ?? '',
        createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      );
}
