import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/chat.dart';

/// Data models (DTOs) for chats/{id} and chats/{id}/messages/{id}.
class ChatThreadModel extends ChatThread {
  const ChatThreadModel({
    required super.id,
    required super.participantIds,
    required super.participantNames,
    super.lastMessage,
    super.lastSenderId,
    super.lastMessageId,
    super.unreadCounts,
    super.blockedBy,
    super.typing,
    super.updatedAt,
  });

  factory ChatThreadModel.fromMap(String id, Map<String, dynamic> map) =>
      ChatThreadModel(
        id: id,
        participantIds: List<String>.from(
          map['participantIds'] as List? ?? const [],
        ),
        participantNames: (map['participantNames'] as Map? ?? const {}).map(
          (k, v) => MapEntry(k.toString(), v.toString()),
        ),
        lastMessage: map['lastMessage'] as String? ?? '',
        lastSenderId: map['lastSenderId'] as String?,
        lastMessageId: map['lastMessageId'] as String?,
        unreadCounts: (map['unreadCounts'] as Map? ?? const {}).map(
          (k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0),
        ),
        blockedBy: List<String>.from(map['blockedBy'] as List? ?? const []),
        typing: {
          for (final e in (map['typing'] as Map? ?? const {}).entries)
            if (e.value is Timestamp)
              e.key.toString(): (e.value as Timestamp).toDate(),
        },
        updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
      );
}

class ChatMessageModel extends ChatMessage {
  const ChatMessageModel({
    super.id,
    required super.senderId,
    required super.text,
    super.createdAt,
    super.readBy,
    super.seenAt,
    super.deleted,
    super.deletedAt,
    super.attachmentUrl,
    super.attachmentName,
    super.attachmentType,
    super.attachmentSize,
  });

  Map<String, dynamic> toMap() => {'senderId': senderId, 'text': text};

  factory ChatMessageModel.fromMap(String id, Map<String, dynamic> map) =>
      ChatMessageModel(
        id: id,
        senderId: map['senderId'] as String? ?? '',
        // Deleted messages never expose the original text, even if
        // an old document still carries it.
        text: map['deleted'] == true
            ? 'Message deleted'
            : map['text'] as String? ?? '',
        createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
        readBy: List<String>.from(map['readBy'] as List? ?? const []),
        seenAt: (map['seenAt'] as Timestamp?)?.toDate(),
        deleted: map['deleted'] == true,
        deletedAt: (map['deletedAt'] as Timestamp?)?.toDate(),
        attachmentUrl: map['deleted'] == true
            ? null
            : map['attachmentUrl'] as String?,
        attachmentName: map['attachmentName'] as String?,
        attachmentType: map['attachmentType'] as String?,
        attachmentSize: (map['attachmentSize'] as num?)?.toInt(),
      );
}
