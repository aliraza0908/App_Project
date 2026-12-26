import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/core/error_reporting.dart';
import 'package:talaash_app/features/auth/domain/account_deletion.dart';
import 'package:talaash_app/features/payments/domain/reconciliation.dart';

EscrowLedgerEntry entry(
  String id,
  String status,
  int amount, {
  String? payoutStatus,
  int? payoutAmount,
  String? tid,
  String? disputeStatus,
}) => EscrowLedgerEntry(
  id: id,
  paymentStatus: status,
  amount: amount,
  payoutStatus: payoutStatus,
  payoutAmount: payoutAmount,
  tid: tid,
  disputeStatus: disputeStatus,
);

void main() {
  group('escrow reconciliation', () {
    test('balanced ledger: every verified rupee is accounted for', () {
      final r = reconcileEscrows([
        entry('a1', 'funded', 5000, tid: 'T1'),
        entry(
          'a2',
          'released',
          8000,
          payoutStatus: 'pending_payout',
          payoutAmount: 8000,
          tid: 'T2',
        ),
        entry(
          'a3',
          'released',
          3000,
          payoutStatus: 'paid',
          payoutAmount: 3000,
          tid: 'T3',
        ),
        entry('a4', 'refunded', 2000, tid: 'T4'),
        entry('a5', 'pending_verification', 4000, tid: 'T5'),
        entry('a6', 'pending', 1000),
      ]);
      expect(r.verifiedInflowAmount, 18000);
      expect(r.accountedAmount, 18000);
      expect(r.heldAmount, 5000);
      expect(r.payoutPendingAmount, 8000);
      expect(r.paidOutAmount, 3000);
      expect(r.refundedAmount, 2000);
      expect(r.toVerifyAmount, 4000);
      expect(r.anomalies, isEmpty);
      expect(r.balanced, isTrue);
    });

    test('anomalies are named, never hidden', () {
      final r = reconcileEscrows([
        entry('a1', 'funded', 5000), // no TID
        entry('a2', 'released', 8000, tid: 'T2'), // no payout state
        entry(
          'a3',
          'released',
          3000,
          payoutStatus: 'paid',
          payoutAmount: 2500,
          tid: 'T2',
        ), // dup TID + amount mismatch
        entry('a4', 'funded', 0, tid: 'T4'), // invalid amount
        entry(
          'a5',
          'pending',
          1000,
          payoutStatus: 'paid',
        ), // paid but not released
      ]);
      expect(r.balanced, isFalse);
      expect(r.anomalies.length, greaterThanOrEqualTo(5));
      expect(r.anomalies.join(' '), contains('no TID'));
      expect(r.anomalies.join(' '), contains('duplicate'));
    });

    test('open disputes are counted as frozen money', () {
      final r = reconcileEscrows([
        entry('a1', 'funded', 5000, tid: 'T1', disputeStatus: 'open'),
        entry(
          'a2',
          'released',
          8000,
          payoutStatus: 'pending_payout',
          tid: 'T2',
          disputeStatus: 'open',
        ),
      ]);
      expect(r.openDisputeCount, 2);
      expect(r.openDisputeAmount, 13000);
      expect(r.balanced, isTrue);
    });
  });

  group('dispute rules', () {
    test('dispute only while Talaash holds the money', () {
      expect(canRaiseDispute(paymentStatus: 'funded'), isTrue);
      expect(
        canRaiseDispute(
          paymentStatus: 'released',
          payoutStatus: 'pending_payout',
        ),
        isTrue,
      );
      expect(
        canRaiseDispute(paymentStatus: 'released', payoutStatus: 'paid'),
        isFalse,
      );
      expect(canRaiseDispute(paymentStatus: 'pending'), isFalse);
      expect(canRaiseDispute(paymentStatus: 'pending_verification'), isFalse);
      expect(canRaiseDispute(paymentStatus: 'refunded'), isFalse);
    });

    test(
      'an already-open dispute cannot be opened twice and freezes money',
      () {
        expect(
          canRaiseDispute(paymentStatus: 'funded', disputeStatus: 'open'),
          isFalse,
        );
        expect(disputeFreezesMoney('open'), isTrue);
        expect(disputeFreezesMoney('resolved_keep'), isFalse);
        expect(disputeFreezesMoney(null), isFalse);
      },
    );

    test('dispute labels are professional English', () {
      expect(disputeStatusLabel('open'), 'Dispute open');
      expect(disputeStatusLabel(null), 'No dispute');
      expect(disputeOutcomes.keys, containsAll(['release', 'refund', 'keep']));
    });
  });

  group('error reporting format', () {
    test('report is bounded and carries no message overflow', () {
      final report = ErrorReporting.formatReport(
        error: StateError('x' * 900),
        context: 'test',
        fatal: false,
        uid: 'u1',
      );
      expect((report['message'] as String).length, 500);
      expect(report['errorType'], 'StateError');
      expect(report['context'], 'test');
      expect(report['uid'], 'u1');
    });
  });

  group('account deletion policy', () {
    test('removes and retains lists are explicit and non-empty', () {
      expect(accountDeletionRemoves.length, greaterThanOrEqualTo(6));
      expect(accountDeletionRetains.length, greaterThanOrEqualTo(3));
      final retained = accountDeletionRetains.join(' ');
      // Financial retention must be disclosed, not hidden.
      expect(retained.toLowerCase(), contains('escrow'));
      expect(retained, contains('reconciliation'));
      final removed = accountDeletionRemoves.join(' ');
      expect(removed, contains('posts'));
      expect(removed, contains('messages'));
    });
  });
}
