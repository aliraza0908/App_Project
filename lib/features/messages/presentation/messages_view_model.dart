import 'package:flutter/foundation.dart';
import '../../../data/store.dart';

/// ViewModel (MVVM) for inbox / conversation views. Thread and message
/// state is hydrated into [TalaashStore] from Firestore; this ViewModel
/// exposes it to views and forwards actions (open, send, start chat,
/// delete, block).
class MessagesViewModel extends ChangeNotifier {
  MessagesViewModel(this._store) {
    _store.addListener(notifyListeners);
  }
  final TalaashStore _store;

  List<TChatThread> get threads => _store.chatThreads;
  List<TChat> get messages => _store.chats;
  String get activeTitle => _store.activeChatTitle;

  /// Exact unread total across all threads (inbox badge).
  int get totalUnread => _store.totalUnreadMessages;
  bool get activeBlocked => _store.activeChatBlocked;
  bool get activeBlockedByMe => _store.activeChatBlockedByMe;

  void openThread(TChatThread thread) => _store.openChat(thread);

  /// Returns a friendly error (validation / rate limit / blocked)
  /// or null when the message was accepted.
  String? send(String text) => _store.sendMessage(text);

  void deleteMessage(TChat message) => _store.deleteChatMessage(message);
  void setBlocked(bool blocked) => _store.setActiveChatBlocked(blocked);

  /// True only when a chat actually opened for [member]. The store
  /// reports start errors via lastWriteError, and success is
  /// verified against the active chat instead of assuming
  /// navigation is safe.
  Future<bool> startChatWith(TMember member) async {
    if (member.uid == null) return false;
    await _store.startChatWith(member);
    return _store.activeChatId != null &&
        _store.activeChatOtherUid == member.uid;
  }

  @override
  void dispose() {
    _store.removeListener(notifyListeners);
    super.dispose();
  }
}
