import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/store.dart';
import '../data/firestore_call_repository.dart';
import '../domain/call.dart';
import 'call_page.dart';

/// Sits above every screen and opens the incoming call screen.
class IncomingCallListener extends StatefulWidget {
  const IncomingCallListener({
    super.key,
    required this.store,
    required this.navigatorKey,
    required this.child,
  });
  final TalaashStore store;
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  State<IncomingCallListener> createState() => _ListenerState();
}

class _ListenerState extends State<IncomingCallListener> {
  StreamSubscription<List<Call>>? _sub;
  String? _uid;
  final _shown = <String>{};

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_listen);
    _listen();
  }

  void _listen() {
    final uid = widget.store.uid;
    if (uid == _uid) return;
    _uid = uid;
    _sub?.cancel();
    if (uid == null) return;
    _sub = FirestoreCallRepository().watchMine(uid).listen((calls) {
      for (final call in calls) {
        if (!CallPage.busy &&
            call.isIncomingFor(uid, DateTime.now()) &&
            _shown.add(call.id)) {
          CallPage.busy = true;
          widget.navigatorKey.currentState?.push(
            MaterialPageRoute(builder: (_) => IncomingCallPage(call: call)),
          );
          return;
        }
      }
    }, onError: (Object e) => debugPrint('Incoming calls: $e'));
  }

  @override
  void dispose() {
    widget.store.removeListener(_listen);
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class IncomingCallPage extends StatefulWidget {
  const IncomingCallPage({super.key, required this.call});
  final Call call;

  @override
  State<IncomingCallPage> createState() => _IncomingState();
}

class _IncomingState extends State<IncomingCallPage> {
  final _repository = FirestoreCallRepository();
  late final StreamSubscription<Call?> _sub;
  late final Timer _buzz;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _buzz = Timer.periodic(
      const Duration(seconds: 1),
      (_) => HapticFeedback.vibrate(),
    );
    _sub = _repository.watch(widget.call.id).listen((call) {
      if (call?.status != CallStatus.ringing) _close();
    });
  }

  void _close() {
    if (_done || !mounted) return;
    _done = true;
    CallPage.busy = false;
    Navigator.of(context).pop();
  }

  void _accept() {
    if (_done) return;
    _done = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => CallPage(call: widget.call, incoming: true),
      ),
    );
  }

  void _reject() {
    _repository
        .finish(widget.call.id, CallStatus.declined)
        .catchError((Object e) => debugPrint('Reject: $e'));
    _close();
  }

  @override
  void dispose() {
    _buzz.cancel();
    _sub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.call.callerName,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text('Incoming ${widget.call.video ? 'video' : 'audio'} call'),
            const SizedBox(height: 48),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: _reject,
                  icon: const Icon(Icons.call_end),
                  label: const Text('Reject'),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Colors.green),
                  onPressed: _accept,
                  icon: const Icon(Icons.call),
                  label: const Text('Accept'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
