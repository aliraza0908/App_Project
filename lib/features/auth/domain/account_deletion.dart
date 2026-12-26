/// What account deletion removes and what it must retain.
///
/// This is the single source of truth shown in Settings before the
/// user confirms, and mirrored in PRIVACY_POLICY.md. Keep the two in
/// sync — a deletion promise the code does not keep is worse than a
/// narrower honest one.
library;

/// Order states that block deletion: money or work still in flight.
const accountDeletionActiveOrderStatuses = <String>{
  'pending_payment',
  'pending_verification',
  'in_progress',
  'delivered',
  'revision_requested',
  'disputed',
};

/// Escrow payment states that block deletion: money held or being checked.
const accountDeletionActiveEscrowStatuses = <String>{
  'pending_verification',
  'funded',
};

/// Clear reasons deletion cannot run yet. Empty means allowed.
List<String> accountDeletionBlockers({
  required int activeOrders,
  required int activeEscrow,
  required bool isAdmin,
}) {
  final blockers = <String>[];
  if (isAdmin) {
    blockers.add(
      'Admin accounts cannot delete themselves, so the platform is never '
      'left without an admin. Ask another admin to remove your admin '
      'access first.',
    );
  }
  if (activeEscrow > 0) {
    blockers.add(
      'You have $activeEscrow escrow payment${activeEscrow == 1 ? '' : 's'} '
      'still held or awaiting verification. Resolve '
      '${activeEscrow == 1 ? 'it' : 'them'} first — money in escrow '
      'cannot be deleted.',
    );
  }
  if (activeOrders > 0) {
    blockers.add(
      'You have $activeOrders active order${activeOrders == 1 ? '' : 's'} '
      '(paid, in progress, delivered, in revision, or disputed). Complete '
      'or cancel ${activeOrders == 1 ? 'it' : 'them'} first, then delete '
      'your account.',
    );
  }
  return blockers;
}

/// The user must type DELETE exactly; anything else is not confirmation.
bool isDeleteConfirmation(String? value) => value?.trim() == 'DELETE';

/// Deleted immediately when the account is deleted.
const accountDeletionRemoves = <String>[
  'Your sign-in account and profile (including payout number)',
  'Your student card image (private storage)',
  'Your posts, gigs, projects and portfolio',
  'Your saved items, connections, follows and notifications',
  'Reviews and endorsements involving you',
  'Reports you submitted and unpaid Premium requests',
  'Pending applications with no money in escrow',
  'Your opportunities, buyer requests, offers and referrals',
  'Your connections and username',
  'The text of messages you sent (shown as "Message deleted")',
  'Your likes on other people\'s posts',
];

/// Retained after deletion, and why. Financial records cannot be
/// erased on request while money is held or was paid out — the
/// other party and the platform need the ledger for disputes and
/// reconciliation. They are kept only for that purpose.
const accountDeletionRetains = <String>[
  'Completed or cancelled orders and escrow, anonymized: amount, '
      'transaction ID and status only — no name, email, phone or '
      'message text. Required for payment reconciliation and disputes.',
  'Active or paid Premium subscription records (same reason, '
      'anonymized the same way)',
  'One audit line that an account was deleted, with counts only and '
      'no personal details',
];
