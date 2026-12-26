import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/calls/domain/call.dart';

void main() {
  final start = DateTime(2026, 1, 1, 10);

  Call call({CallStatus status = CallStatus.ringing, DateTime? end}) => Call(
        id: '1',
        callerId: 'a',
        calleeId: 'b',
        callerName: 'Ali',
        calleeName: 'Sara',
        video: false,
        status: status,
        createdAt: start,
        answeredAt: end == null ? null : start,
        endedAt: end,
      );

  test('duration counts only answered calls', () {
    expect(call().duration, Duration.zero);
    expect(call(end: start.add(const Duration(seconds: 75))).duration,
        const Duration(seconds: 75));
  });

  test('only the person being called sees a fresh ringing call', () {
    final soon = start.add(const Duration(seconds: 10));
    expect(call().isIncomingFor('b', soon), isTrue);
    expect(call().isIncomingFor('a', soon), isFalse);
    expect(call(status: CallStatus.ended).isIncomingFor('b', soon), isFalse);
    expect(call().isIncomingFor('b', start.add(const Duration(hours: 1))),
        isFalse);
  });

  test('history shows the other person', () {
    expect(call().otherName('a'), 'Sara');
    expect(call().otherName('b'), 'Ali');
  });
}
