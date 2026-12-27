import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/calls/data/ice_config.dart';

void main() {
  test('STUN only when no TURN is configured', () {
    final servers = iceServers(turnUrl: '');
    expect(servers.length, 1);
    expect(servers.single['urls'], contains('stun:'));
  });

  test('TURN relay is added from build config', () {
    final servers = iceServers(
      turnUrl: 'turn:turn.example.com:3478',
      turnUsername: 'user',
      turnCredential: 'secret',
    );
    expect(servers.length, 2);
    expect(servers[1]['urls'], 'turn:turn.example.com:3478');
    expect(servers[1]['username'], 'user');
    expect(servers[1]['credential'], 'secret');
  });
}
