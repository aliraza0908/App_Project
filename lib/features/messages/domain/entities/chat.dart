/// Domain entities for messaging: a thread and one message inside it.
class ChatThread {
  const ChatThread({
    required this.id,
    required this.participantIds,
    required this.participantNames,
    this.lastMessage = '',
    this.updatedAt,
  });
  final String id;
  final List<String> participantIds;
  final Map<String, String> participantNames;
  final String lastMessage;
  final DateTime? updatedAt;

  String otherName(String myUid) {
    for (final entry in participantNames.entries) {
      if (entry.key != myUid) return entry.value;
    }
    return 'Conversation';
  }
}

class ChatMessage {
  const ChatMessage({this.id = '', required this.senderId, required this.text, this.createdAt});
  final String id;
  final String senderId;
  final String text;
  final DateTime? createdAt;
}
