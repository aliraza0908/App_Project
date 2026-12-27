import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/calls/domain/call.dart';

void main() {
  test('status names match the Firestore rules', () {
    expect(CallStatus.values.map((s) => s.name), [
      'ringing',
      'accepted',
      'declined',
      'missed',
      'ended',
    ]);
  });
}
