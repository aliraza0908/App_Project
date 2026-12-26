/// Escrow reconciliation + dispute rules (pure domain logic, unit
/// tested). Money on Talaash moves manually (JazzCash/Easypaisa TID
/// + admin verification), so the admin needs one honest ledger view:
/// every verified rupee must be accounted for as still held in
/// escrow, released to the seller (payout pending or paid), or
/// refunded to the payer. Anything else is an anomaly to investigate,
/// never silently hidden.
library;

/// One escrow row, as read from an applications document.
class EscrowLedgerEntry {
  const EscrowLedgerEntry({
    required this.id,
    required this.paymentStatus,
    required this.amount,
    this.payoutStatus,
    this.payoutAmount,
    this.tid,
    this.disputeStatus,
  });

  final String id;

  /// pending | pending_verification | funded | released | refunded
  final String paymentStatus;
  final int amount;

  /// pending_payout | paid | cancelled (null before release)
  final String? payoutStatus;
  final int? payoutAmount;
  final String? tid;

  /// open | resolved_release | resolved_refund | resolved_keep
  final String? disputeStatus;

  bool get disputeOpen => disputeStatus == 'open';

  /// Money the admin has verified as received into escrow.
  bool get verifiedInflow =>
      paymentStatus == 'funded' ||
      paymentStatus == 'released' ||
      paymentStatus == 'refunded';
}

class ReconciliationSummary {
  const ReconciliationSummary({
    required this.toVerifyCount,
    required this.toVerifyAmount,
    required this.heldCount,
    required this.heldAmount,
    required this.payoutPendingCount,
    required this.payoutPendingAmount,
    required this.paidOutCount,
    required this.paidOutAmount,
    required this.refundedCount,
    required this.refundedAmount,
    required this.openDisputeCount,
    required this.openDisputeAmount,
    required this.verifiedInflowAmount,
    required this.accountedAmount,
    required this.anomalies,
  });

  final int toVerifyCount;
  final int toVerifyAmount;

  /// Funded and still in escrow (not released, not refunded).
  final int heldCount;
  final int heldAmount;

  /// Released, admin still has to transfer to the seller.
  final int payoutPendingCount;
  final int payoutPendingAmount;

  /// Released and payout transferred to the seller.
  final int paidOutCount;
  final int paidOutAmount;

  final int refundedCount;
  final int refundedAmount;

  final int openDisputeCount;
  final int openDisputeAmount;

  /// funded + released + refunded: all money verified into escrow.
  final int verifiedInflowAmount;

  /// held + released + refunded. Must equal [verifiedInflowAmount];
  /// the two are computed independently so a mismatch is visible.
  final int accountedAmount;

  /// Human-readable ledger problems (missing TID, duplicate TID,
  /// released without payout state, payout amount mismatch, ...).
  final List<String> anomalies;

  bool get balanced =>
      verifiedInflowAmount == accountedAmount && anomalies.isEmpty;
}

ReconciliationSummary reconcileEscrows(List<EscrowLedgerEntry> entries) {
  int count(bool Function(EscrowLedgerEntry) test) =>
      entries.where(test).length;
  int amount(bool Function(EscrowLedgerEntry) test) =>
      entries.where(test).fold(0, (sum, e) => sum + e.amount);

  final anomalies = <String>[];
  final seenTids = <String, String>{};
  for (final e in entries) {
    if (e.verifiedInflow) {
      if (e.amount <= 0) {
        anomalies.add('${e.id}: ${e.paymentStatus} escrow has no valid amount');
      }
      final tid = e.tid?.trim() ?? '';
      if (tid.isEmpty) {
        anomalies.add(
          '${e.id}: ${e.paymentStatus} escrow has no TID on record',
        );
      } else if (seenTids.containsKey(tid)) {
        anomalies.add(
          '${e.id}: TID already used by ${seenTids[tid]} (duplicate funding proof)',
        );
      } else {
        seenTids[tid] = e.id;
      }
    }
    if (e.paymentStatus == 'released') {
      if (e.payoutStatus != 'pending_payout' && e.payoutStatus != 'paid') {
        anomalies.add(
          '${e.id}: released escrow has no payout state (${e.payoutStatus ?? 'missing'})',
        );
      }
      if (e.payoutAmount != null && e.payoutAmount != e.amount) {
        anomalies.add(
          '${e.id}: payout amount PKR ${e.payoutAmount} does not match escrow PKR ${e.amount}',
        );
      }
    }
    if (e.payoutStatus == 'paid' && e.paymentStatus != 'released') {
      anomalies.add(
        '${e.id}: payout marked paid but escrow is ${e.paymentStatus}',
      );
    }
    if (e.disputeOpen &&
        e.paymentStatus != 'funded' &&
        !(e.paymentStatus == 'released' &&
            e.payoutStatus == 'pending_payout')) {
      anomalies.add(
        '${e.id}: open dispute on ${e.paymentStatus} escrow (money not held)',
      );
    }
  }

  final held = amount((e) => e.paymentStatus == 'funded');
  final released = amount((e) => e.paymentStatus == 'released');
  final refunded = amount((e) => e.paymentStatus == 'refunded');
  return ReconciliationSummary(
    toVerifyCount: count((e) => e.paymentStatus == 'pending_verification'),
    toVerifyAmount: amount((e) => e.paymentStatus == 'pending_verification'),
    heldCount: count((e) => e.paymentStatus == 'funded'),
    heldAmount: held,
    payoutPendingCount: count(
      (e) =>
          e.paymentStatus == 'released' && e.payoutStatus == 'pending_payout',
    ),
    payoutPendingAmount: amount(
      (e) =>
          e.paymentStatus == 'released' && e.payoutStatus == 'pending_payout',
    ),
    paidOutCount: count(
      (e) => e.paymentStatus == 'released' && e.payoutStatus == 'paid',
    ),
    paidOutAmount: amount(
      (e) => e.paymentStatus == 'released' && e.payoutStatus == 'paid',
    ),
    refundedCount: count((e) => e.paymentStatus == 'refunded'),
    refundedAmount: refunded,
    openDisputeCount: count((e) => e.disputeOpen),
    openDisputeAmount: amount((e) => e.disputeOpen),
    verifiedInflowAmount: amount((e) => e.verifiedInflow),
    accountedAmount: held + released + refunded,
    anomalies: anomalies,
  );
}

/// A dispute can be raised only while Talaash actually holds the
/// money: escrow funded, or released but the payout has not been
/// transferred yet. Before funding there is nothing to dispute (the
/// payer simply does not pay); after payout the money has left.
bool canRaiseDispute({
  required String paymentStatus,
  String? payoutStatus,
  String? disputeStatus,
}) {
  if (disputeStatus == 'open') return false;
  return paymentStatus == 'funded' ||
      (paymentStatus == 'released' && payoutStatus == 'pending_payout');
}

/// While a dispute is open the payer cannot release/refund and the
/// admin cannot pay out — only an admin resolution moves the money.
bool disputeFreezesMoney(String? disputeStatus) => disputeStatus == 'open';

/// Admin resolution outcomes for an open dispute.
const disputeOutcomes = <String, String>{
  'release': 'Release to seller',
  'refund': 'Refund to payer',
  'keep': 'Keep escrow as it is',
};

String disputeStatusLabel(String? status) => switch (status) {
  'open' => 'Dispute open',
  'resolved_release' => 'Dispute resolved: released to seller',
  'resolved_refund' => 'Dispute resolved: refunded to payer',
  'resolved_keep' => 'Dispute resolved: escrow kept',
  _ => 'No dispute',
};
