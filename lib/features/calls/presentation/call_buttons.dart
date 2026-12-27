import 'package:flutter/material.dart';

import '../../../data/store.dart';
import '../domain/call.dart';
import 'call_history_page.dart';
import 'call_page.dart';

/// Audio, video and history buttons, shown only for connected members.
class CallButtons extends StatelessWidget {
  const CallButtons({super.key, required this.otherUid});
  final String? otherUid;

  @override
  Widget build(BuildContext context) {
    final store = TalaashScope.of(context);
    final member = store.members.where((m) => m.uid == otherUid).firstOrNull;
    final uid = store.uid;
    if (uid == null ||
        otherUid == null ||
        member == null ||
        member.blocked ||
        member.connectionState != 'connected') {
      return const SizedBox.shrink();
    }
    Widget button(IconData icon, String label, Widget page) => IconButton(
      tooltip: label,
      icon: Icon(icon),
      onPressed: () =>
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => page)),
    );
    Widget callPage(bool video) => CallPage(
      call: Call(
        id: '',
        callerId: uid,
        calleeId: otherUid!,
        callerName: store.name,
        calleeName: member.name,
        video: video,
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.call_outlined, 'Audio call', callPage(false)),
        button(Icons.videocam_outlined, 'Video call', callPage(true)),
        button(Icons.history, 'Call history', CallHistoryPage(uid: uid)),
      ],
    );
  }
}
