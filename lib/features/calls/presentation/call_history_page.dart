import 'package:flutter/material.dart';

import '../data/firestore_call_repository.dart';
import '../domain/call.dart';
import '../domain/call_history_text.dart';

/// Who I talked to, when and for how long.
class CallHistoryPage extends StatefulWidget {
  const CallHistoryPage({super.key, required this.uid});
  final String uid;

  @override
  State<CallHistoryPage> createState() => _CallHistoryPageState();
}

class _CallHistoryPageState extends State<CallHistoryPage> {
  late final Stream<List<Call>> _calls = FirestoreCallRepository().watchMine(
    widget.uid,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Call history')),
    body: StreamBuilder<List<Call>>(
      stream: _calls,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Could not load call history.'));
        }
        final calls = snapshot.data;
        if (calls == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (calls.isEmpty) {
          return const Center(child: Text('No calls yet.'));
        }
        return ListView.separated(
          itemCount: calls.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) => _tile(calls[index]),
        );
      },
    ),
  );

  Widget _tile(Call call) {
    final outgoing = call.callerId == widget.uid;
    final missed = !outgoing && call.status == CallStatus.missed;
    return ListTile(
      leading: CircleAvatar(
        child: Icon(call.video ? Icons.videocam : Icons.call),
      ),
      title: Text(call.otherName(widget.uid)),
      subtitle: Text(
        '${outgoing ? 'Outgoing' : 'Incoming'} · '
        '${formatCallTime(call.createdAt)}',
      ),
      trailing: Text(
        callResult(call, widget.uid),
        style: TextStyle(color: missed ? Colors.red : null),
      ),
    );
  }
}
