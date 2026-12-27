import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/calls/domain/call.dart';

void main() {
  Call call({DateTime? answeredAt}) => Call(
    id: '1',
    callerId: 'a',
    calleeId: 'b',
    callerName: 'Ali',
    calleeName: 'Sara',
    video: true,
    answeredAt: answeredAt,
  );

  test('a call still in progress has no final duration', () {
    expect(call(answeredAt: DateTime(2026)).duration, Duration.zero);
  });

  test('a call without a saved time yet still rings', () {
    expect(call().isIncomingFor('b', DateTime(2026)), isTrue);
  });
}
