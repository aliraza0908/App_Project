import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/payments/domain/manual_payment.dart';
import 'package:talaash_app/features/payments/domain/payment_gateway.dart';

void main() {
  group('manual JazzCash/Easypaisa payment', () {
    test('account details shown to payers', () {
      expect(manualPaymentNumber, '03336868936');
      expect(manualPaymentNumberDisplay, '0333-6868936');
      expect(manualPaymentAccountTitle, 'Muhammad Ali Raza');
      expect(manualPaymentMethods.keys, containsAll(['jazzcash', 'easypaisa']));
      expect(manualPaymentMethodLabel('jazzcash'), 'JazzCash');
      expect(manualPaymentMethodLabel('easypaisa'), 'Easypaisa');
    });

    test('escrow transitions include admin verification', () {
      // Payer submits TID, admin verifies or rejects.
      expect(canTransitionPayment('pending', 'pending_verification'), isTrue);
      expect(canTransitionPayment('pending_verification', 'funded'), isTrue);
      expect(canTransitionPayment('pending_verification', 'pending'), isTrue);
      // Then the usual escrow steps.
      expect(canTransitionPayment('funded', 'released'), isTrue);
      expect(canTransitionPayment('funded', 'refunded'), isTrue);
      // No skipping verification or going backwards after funding.
      expect(canTransitionPayment('pending_verification', 'released'), isFalse);
      expect(canTransitionPayment('pending_verification', 'refunded'), isFalse);
      expect(canTransitionPayment('funded', 'pending_verification'), isFalse);
      expect(canTransitionPayment('funded', 'pending'), isFalse);
      expect(canTransitionPayment('released', 'pending'), isFalse);
      expect(canTransitionPayment('pending', 'released'), isFalse);
    });

    test('TID validation', () {
      expect(isValidTid('123456789012'), isTrue);
      expect(isValidTid(' 12345678901 '), isTrue);
      expect(isValidTid('ABC-123456'), isTrue);
      expect(isValidTid('12345'), isFalse);
      expect(isValidTid(''), isFalse);
      expect(isValidTid('1234 567890'), isFalse);
      expect(isValidTid('TID#123456'), isFalse);
    });

    test('payment status labels are professional English', () {
      expect(paymentStatusLabel('pending'), 'Pending');
      expect(
        paymentStatusLabel('pending_verification'),
        'Pending verification',
      );
      expect(paymentStatusLabel('funded'), 'Funded (escrow)');
      expect(paymentStatusLabel('released'), 'Released');
      expect(paymentStatusLabel('refunded'), 'Refunded');
    });
  });
}
