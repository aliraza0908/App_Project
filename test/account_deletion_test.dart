import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/auth/domain/account_deletion.dart';

void main() {
  group('account deletion blockers', () {
    test('clear account can delete', () {
      expect(
        accountDeletionBlockers(
          activeOrders: 0,
          activeEscrow: 0,
          isAdmin: false,
        ),
        isEmpty,
      );
    });

    test('active order blocks with a clear message', () {
      final blockers = accountDeletionBlockers(
        activeOrders: 1,
        activeEscrow: 0,
        isAdmin: false,
      );
      expect(blockers, hasLength(1));
      expect(blockers.first, contains('active order'));
      expect(blockers.first, contains('Complete or cancel it first'));
    });

    test('held escrow blocks', () {
      final blockers = accountDeletionBlockers(
        activeOrders: 0,
        activeEscrow: 2,
        isAdmin: false,
      );
      expect(blockers.first, contains('escrow'));
      expect(blockers.first, contains('cannot be deleted'));
    });

    test('admin cannot self-delete', () {
      final blockers = accountDeletionBlockers(
        activeOrders: 0,
        activeEscrow: 0,
        isAdmin: true,
      );
      expect(blockers.first, contains('Admin accounts'));
    });

    test('completed and cancelled never block', () {
      expect(
        accountDeletionActiveOrderStatuses,
        isNot(contains('completed')),
      );
      expect(
        accountDeletionActiveOrderStatuses,
        isNot(contains('cancelled')),
      );
      expect(
        accountDeletionActiveEscrowStatuses,
        containsAll(['pending_verification', 'funded']),
      );
    });
  });

  group('typed confirmation', () {
    test('DELETE exactly', () {
      expect(isDeleteConfirmation('DELETE'), isTrue);
      expect(isDeleteConfirmation(' DELETE '), isTrue);
      expect(isDeleteConfirmation('delete'), isFalse);
      expect(isDeleteConfirmation(''), isFalse);
      expect(isDeleteConfirmation(null), isFalse);
    });
  });

  test('promise lists stay honest and English', () {
    expect(accountDeletionRemoves.join(' '), contains('student card'));
    expect(accountDeletionRetains.join(' '), contains('anonymized'));
    expect(accountDeletionRetains.join(' '), contains('no name, email, phone'));
  });
}
