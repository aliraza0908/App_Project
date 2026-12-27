import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/calls/domain/call.dart';
import 'package:talaash_app/features/calls/domain/call_history_text.dart';

void main() {
  Call call(CallStatus status, {int seconds = 0}) => Call(
    id: '1',
    callerId: 'a',
    calleeId: 'b',
    callerName: 'Ali',
    calleeName: 'Sara',
    video: false,
    status: status,
    answeredAt: DateTime(2026, 1, 1, 10),
    endedAt: DateTime(2026, 1, 1, 10).add(Duration(seconds: seconds)),
  );

  test('a finished call shows how long it lasted', () {
    expect(callResult(call(CallStatus.ended, seconds: 65), 'a'), '1:05');
  });

  test('a missed call reads differently for each person', () {
    expect(callResult(call(CallStatus.missed), 'a'), 'No answer');
    expect(callResult(call(CallStatus.missed), 'b'), 'Missed');
  });

  test('call time is shown as day, month, year and time', () {
    expect(formatCallTime(DateTime(2026, 3, 5, 9, 7)), '05/03/2026 09:07');
    expect(formatCallTime(null), 'Just now');
  });
}
