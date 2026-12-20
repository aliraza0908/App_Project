import 'package:flutter/foundation.dart';
import '../../../data/store.dart';

/// ViewModel (MVVM) for inbox / conversation views. Thread and message
/// state is hydrated into [TalaashStore] from Firestore; this ViewModel
/// exposes it to views and forwards actions (open, send, start chat).
class MessagesViewModel extends ChangeNotifier {
  MessagesViewModel(this._store) {
    _store.addListener(notifyListeners);
  }
  final TalaashStore _store;

  List<TChatThread> get threads => _store.chatThreads;
  List<TChat> get messages => _store.chats;
  String get activeTitle => _store.activeChatTitle;

  void openThread(TChatThread thread) => _store.openChat(thread);
  void send(String text) => _store.sendMessage(text);

  /// True only when a chat actually opened for [member]. The store
  /// swallows start errors, so success is verified against the
  /// active chat instead of assuming navigation is safe.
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
