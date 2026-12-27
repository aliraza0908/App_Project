/// ICE servers for calls.
///
/// STUN alone connects most home networks, but calls between two
/// mobile-data phones behind strict NAT often need a TURN relay.
/// No TURN server is configured yet: pass one at build time once a
/// TURN server exists (coturn on a VPS, or a provider such as
/// Twilio/Metered):
///
///   flutter build apk --release \
///     --dart-define=TURN_URL=turn:turn.example.com:3478 \
///     --dart-define=TURN_USERNAME=... \
///     --dart-define=TURN_CREDENTIAL=...
///
/// Credentials come from build config only, never from git.
const _turnUrl = String.fromEnvironment('TURN_URL');
const _turnUsername = String.fromEnvironment('TURN_USERNAME');
const _turnCredential = String.fromEnvironment('TURN_CREDENTIAL');

bool get turnConfigured => _turnUrl.isNotEmpty;

List<Map<String, dynamic>> iceServers({
  String turnUrl = _turnUrl,
  String turnUsername = _turnUsername,
  String turnCredential = _turnCredential,
}) => [
  {
    'urls': 'stun:stun.l.google.com:19302',
  },
  if (turnUrl.isNotEmpty)
    {
      'urls': turnUrl,
      if (turnUsername.isNotEmpty) 'username': turnUsername,
      if (turnCredential.isNotEmpty) 'credential': turnCredential,
    },
];
