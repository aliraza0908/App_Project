import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/verification/domain/verification_logic.dart';

void main() {
  test('rejected student sees reason and resubmit action', () {
    final s = verificationSteps(
      role: 'student',
      emailVerified: true,
      studentVerified: false,
      studentStatus: 'rejected',
      rejectionReason: 'Blurry photo',
      rollNumber: '123',
      companyStatus: '',
      companyRejectionReason: '',
      profilePercent: 100,
      profileMissing: [],
    );
    expect(s[1].status, StepStatus.rejected);
    expect(s[1].detail, contains('Blurry'));
    expect(s[1].actionLabel, 'Upload card again');
    expect(verificationPercent(s), 67);
  });
  test('company pending and profile missing listed', () {
    final s = verificationSteps(
      role: 'client',
      emailVerified: true,
      studentVerified: false,
      studentStatus: 'none',
      rejectionReason: '',
      rollNumber: '',
      companyStatus: 'pending',
      companyRejectionReason: '',
      profilePercent: 50,
      profileMissing: ['Add your city'],
    );
    expect(s[1].status, StepStatus.pending);
    expect(s[2].detail, contains('Add your city'));
  });
}
