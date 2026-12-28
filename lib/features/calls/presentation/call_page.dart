import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';

import '../data/call_session.dart';
import '../data/firestore_call_repository.dart';
import '../domain/call.dart';

/// Outgoing and active call. [incoming] true means we are answering.
class CallPage extends StatefulWidget {
  const CallPage({super.key, required this.call, this.incoming = false});
  final Call call;
  final bool incoming;

  /// True while a call screen is open, so a second call does not ring.
  static bool busy = false;

  @override
  State<CallPage> createState() => _CallPageState();
}

class _CallPageState extends State<CallPage> {
  late final session =
      CallSession(FirestoreCallRepository(), video: widget.call.video);

  @override
  // Marks the call as active and starts or answers its session; skipping setup
  // can allow duplicate incoming rings or leave this screen without a call.
  void initState() {
    super.initState();
    CallPage.busy = true;
    session.addListener(_closeWhenOver);
    widget.incoming
        ? session.answer(widget.call)
        : session.startOutgoing(widget.call);
  }

  // Closes the screen after a finished call but preserves permission guidance;
  // omitting this check can strand users or hide the settings recovery prompt.
  void _closeWhenOver() {
    if (!session.over) return;
    session.removeListener(_closeWhenOver);
    // A permission message stays until the user closes it.
    if (session.permissionDenied) return;
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  // Resets the global busy marker and releases media/session resources;
  // skipping cleanup can block future calls or keep microphone/camera active.
  void dispose() {
    CallPage.busy = false;
    session.dispose();
    super.dispose();
  }

  // Keeps call controls visually and accessibly consistent; losing the tooltip
  // or action wiring can make mute, camera, or hang-up controls unclear.
  Widget _button(IconData icon, String label, VoidCallback onTap,
          {Color color = Colors.white24}) =>
      IconButton.filled(
        tooltip: label,
        iconSize: 30,
        padding: const EdgeInsets.all(16),
        style: IconButton.styleFrom(
            backgroundColor: color, foregroundColor: Colors.white),
        onPressed: onTap,
        icon: Icon(icon),
      );

  @override
  // Rebuilds remote/local video, status, and controls from live session state;
  // incorrect rendering can hide call actions or show media after the call ends.
  Widget build(BuildContext context) {
    final name =
        widget.incoming ? widget.call.callerName : widget.call.calleeName;
    return Scaffold(
      backgroundColor: Colors.black,
      body: ListenableBuilder(
        listenable: session,
        builder: (context, _) => Stack(fit: StackFit.expand, children: [
          if (widget.call.video && !session.over)
            RTCVideoView(session.remoteView,
                objectFit:
                    RTCVideoViewObjectFit.RTCVideoViewObjectFitCover),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                Text(name,
                    style:
                        const TextStyle(color: Colors.white, fontSize: 28)),
                const SizedBox(height: 8),
                Text(session.status,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70)),
                const Spacer(),
                if (widget.call.video && !session.over && !session.cameraOff)
                  Align(
                    alignment: Alignment.centerRight,
                    child: SizedBox(
                        width: 110,
                        height: 150,
                        child: RTCVideoView(session.localView, mirror: true)),
                  ),
                const SizedBox(height: 24),
                if (session.permissionDenied) ...[
                  const FilledButton(
                      onPressed: openAppSettings,
                      child: Text('Open Settings')),
                  TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close')),
                ] else if (!session.over)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _button(session.muted ? Icons.mic_off : Icons.mic,
                          session.muted ? 'Unmute' : 'Mute',
                          session.toggleMute),
                      if (widget.call.video)
                        _button(
                            session.cameraOff
                                ? Icons.videocam_off
                                : Icons.videocam,
                            session.cameraOff ? 'Camera on' : 'Camera off',
                            session.toggleCamera),
                      _button(Icons.call_end, 'End call', session.end,
                          color: Colors.red),
                    ],
                  ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
