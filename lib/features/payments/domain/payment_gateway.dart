/// Payment gateway abstraction (domain layer).
///
/// Escrow lifecycle on an application:
///   pending -> pending_verification -> funded -> released (or refunded)
///                     (manual JazzCash/Easypaisa TID submitted;
///                      admin verifies -> funded, or rejects -> pending)
///   pending -> funded is the future Stripe path only; the payer can
///   never self-fund a manual payment (enforced in firestore.rules).
///
/// A real charge must NEVER use a secret key inside the app. The
/// production path is: app -> your backend (creates a Stripe
/// PaymentIntent with the secret key) -> Stripe. See
/// StripePaymentGateway and PLAY_STORE.md for exactly what Ali must
/// provide. Until then TestModePaymentGateway simulates the flow in
/// test mode — no real money moves, and the UI labels it clearly.
abstract class PaymentGateway {
  bool get isTestMode;
  Future<void> fundEscrow({
    required String applicationId,
    required int amountPkr,
  });
  Future<void> releaseEscrow({
    required String applicationId,
    required int amountPkr,
  });
  Future<void> refundEscrow({
    required String applicationId,
    required int amountPkr,
  });
}

class PaymentException implements Exception {
  const PaymentException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Valid escrow transitions; anything else is rejected.
bool canTransitionPayment(String from, String to) => switch ((from, to)) {
  ('pending', 'pending_verification') => true,
  ('pending_verification', 'funded') => true,
  ('pending_verification', 'pending') => true,
  ('pending', 'funded') => true,
  ('funded', 'released') => true,
  ('funded', 'refunded') => true,
  _ => false,
};
