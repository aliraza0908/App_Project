import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../domain/call.dart';
import '../domain/call_repository.dart';
import 'call_permissions.dart';
import 'ice_config.dart';

/// One live call on this phone: media, connection and signalling.
class CallSession extends ChangeNotifier {
  CallSession(this.repository, {required this.video});

  final CallRepository repository;
  final bool video;
  final localView = RTCVideoRenderer();
  final remoteView = RTCVideoRenderer();

  String status = 'Connecting…';
  bool muted = false, cameraOff = false, permissionDenied = false;
  bool over = false;

  RTCPeerConnection? _peer;
  MediaStream? _media;
  String? _callId;
  bool _isCaller = false, _answered = false, _closed = false;
  bool _answerApplied = false;
  final _pending = <Map<String, dynamic>>[];
  final _subs = <StreamSubscription<dynamic>>[];
  Timer? _ringTimer;

  Future<void> startOutgoing(Call draft) => _guard(() async {
        _isCaller = true;
        if (!await _openMedia()) return;
        final offer = await _peer!.createOffer();
        await _peer!.setLocalDescription(offer);
        final id = await repository.start(Call(
          id: '',
          callerId: draft.callerId,
          calleeId: draft.calleeId,
          callerName: draft.callerName,
          calleeName: draft.calleeName,
          video: video,
          offer: offer.toMap(),
        ));
        // The user hung up while the call was still being saved.
        if (_closed) return repository.finish(id, CallStatus.missed);
        _callId = id;
        for (final candidate in _pending) {
          await repository.addCandidate(id,
              fromCaller: true, candidate: candidate);
        }
        _pending.clear();
        _setStatus('Ringing…');
        _ringTimer = Timer(const Duration(seconds: 45), () => end('No answer'));
        _watch(id);
      });

  Future<void> answer(Call call) => _guard(() async {
        _callId = call.id;
        _watch(call.id);
        if (!await _openMedia()) return;
        await _peer!.setRemoteDescription(_description(call.offer!));
        _listenCandidates(call.id);
        final answer = await _peer!.createAnswer();
        await _peer!.setLocalDescription(answer);
        if (_closed) return;
        await repository.accept(call.id, answer.toMap());
        _answered = true;
      });

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('Call failed: $e');
      await end('Could not connect the call');
    }
  }

  Future<bool> _openMedia() async {
    await localView.initialize();
    await remoteView.initialize();
    final problem = await requestCallPermissions(video: video);
    if (problem != null) {
      permissionDenied = true;
      await end(problem);
      return false;
    }
    _media = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': video ? {'facingMode': 'user'} : false,
    });
    if (_closed) {
      await _release();
      return false;
    }
    localView.srcObject = _media;
    final peer = await createPeerConnection({
      'iceServers': iceServers(),
    });
    _peer = peer;
    peer.onTrack = (event) {
      if (event.streams.isEmpty) return;
      remoteView.srcObject = event.streams.first;
      _notify();
    };
    peer.onIceCandidate = (c) {
      final map = <String, dynamic>{
        'candidate': c.candidate,
        'sdpMid': c.sdpMid,
        'sdpMLineIndex': c.sdpMLineIndex,
      };
      final id = _callId;
      if (id == null) {
        _pending.add(map);
      } else {
        repository
            .addCandidate(id, fromCaller: _isCaller, candidate: map)
            .catchError((Object e) => debugPrint('Candidate: $e'));
      }
    };
    peer.onConnectionState = (state) {
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        _setStatus('Connected');
      } else if (state ==
          RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        end('Connection lost');
      }
    };
    for (final track in _media!.getTracks()) {
      await peer.addTrack(track, _media!);
    }
    await Helper.setSpeakerphoneOn(video);
    _notify();
    return true;
  }

  void _watch(String id) => _subs.add(repository.watch(id).listen((call) async {
        if (call == null || _closed) return;
        if (call.status == CallStatus.accepted &&
            _isCaller &&
            !_answerApplied &&
            call.answer != null) {
          _answerApplied = true;
          _answered = true;
          _ringTimer?.cancel();
          await _peer!.setRemoteDescription(_description(call.answer!));
          _listenCandidates(id);
        } else if (call.status == CallStatus.declined) {
          await end('Call declined');
        } else if (call.status == CallStatus.ended ||
            call.status == CallStatus.missed) {
          await end('Call ended');
        }
      }));

  void _listenCandidates(String id) => _subs.add(repository
      .watchCandidates(id, fromCaller: !_isCaller)
      .listen((c) => _peer?.addCandidate(RTCIceCandidate(
          c['candidate'] as String?,
          c['sdpMid'] as String?,
          c['sdpMLineIndex'] as int?))));

  RTCSessionDescription _description(Map<String, dynamic> map) =>
      RTCSessionDescription(map['sdp'] as String?, map['type'] as String?);

  void toggleMute() {
    muted = !muted;
    for (final track in _media?.getAudioTracks() ?? []) {
      track.enabled = !muted;
    }
    _notify();
  }

  void toggleCamera() {
    cameraOff = !cameraOff;
    for (final track in _media?.getVideoTracks() ?? []) {
      track.enabled = !cameraOff;
    }
    _notify();
  }

  Future<void> end([String reason = 'Call ended']) async {
    if (_closed) return;
    _closed = true;
    over = true;
    _setStatus(reason);
    final id = _callId;
    if (id != null) {
      final result = _answered
          ? CallStatus.ended
          : (_isCaller ? CallStatus.missed : CallStatus.declined);
      // Not awaited: the write may wait for internet. It fails
      // harmlessly if the other phone already closed the call.
      repository
          .finish(id, result)
          .catchError((Object e) => debugPrint('Finish: $e'));
    }
    await _release();
  }

  Future<void> _release() async {
    _ringTimer?.cancel();
    for (final sub in _subs) {
      sub.cancel();
    }
    for (final track in _media?.getTracks() ?? []) {
      await track.stop();
    }
    await _media?.dispose();
    _media = null;
    await _peer?.close();
    _peer = null;
  }

  bool _disposed = false;
  void _setStatus(String value) {
    status = value;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    end().whenComplete(() {
      localView.dispose();
      remoteView.dispose();
    });
    super.dispose();
  }
}
