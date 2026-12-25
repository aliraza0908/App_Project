/// What account deletion removes and what it must retain.
///
/// This is the single source of truth shown in Settings before the
/// user confirms, and mirrored in PRIVACY_POLICY.md. Keep the two in
/// sync — a deletion promise the code does not keep is worse than a
/// narrower honest one.
library;

/// Deleted immediately when the account is deleted.
const accountDeletionRemoves = <String>[
  'Your sign-in account and profile (including payout number)',
  'Your student card image (private storage)',
  'Your posts, gigs, projects and portfolio',
  'Your saved items, connections, follows and notifications',
  'Reviews and endorsements involving you',
  'Reports you submitted and unpaid Premium requests',
  'Pending applications with no money in escrow',
  'The text of messages you sent (shown as "Message deleted")',
  'Your likes on other people\'s posts',
];

/// Retained after deletion, and why. Financial records cannot be
/// erased on request while money is held or was paid out — the
/// other party and the platform need the ledger for disputes and
/// reconciliation. They are kept only for that purpose.
const accountDeletionRetains = <String>[
  'Escrow records where money was funded, released or refunded '
      '(amount, TID, status) — required for payment reconciliation '
      'and dispute history',
  'Active or paid Premium subscription records (same reason)',
  'Comments you wrote on other people\'s posts and notifications '
      'already delivered to other users — ask us and an admin will '
      'remove them',
  'Images already uploaded to our media host (Cloudinary) — ask us '
      'and an admin will delete them',
];
