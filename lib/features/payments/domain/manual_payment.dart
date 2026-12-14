/// Manual JazzCash / Easypaisa escrow funding (domain layer).
///
/// Flow: payer sends the escrow amount to the Talaash JazzCash or
/// Easypaisa number below, then submits the transaction id (TID) and
/// an optional screenshot in the app. The application moves
///   pending -> pending_verification -> funded   (admin verifies)
///                                   -> pending  (admin rejects, with note)
/// and then the usual funded -> released / refunded steps apply.
/// Stripe stays a future, disabled option until a backend exists
/// (see payment_gateway.dart).
library;

/// Number shown to payers for both JazzCash and Easypaisa
/// (Ali's number, confirmed 14 Dec 2026).
const manualPaymentNumber = '03336868936';
const manualPaymentNumberDisplay = '0333-6868936';

/// Account title shown to payers (confirmed by Ali, 14 Dec 2026).
const manualPaymentAccountTitle = 'Muhammad Ali Raza';

/// Supported manual methods: stored value -> display label.
const manualPaymentMethods = <String, String>{
  'jazzcash': 'JazzCash',
  'easypaisa': 'Easypaisa',
};

String manualPaymentMethodLabel(String? method) =>
    manualPaymentMethods[method] ?? 'Manual payment';

/// Human label for an escrow payment status (payer/admin UI).
String paymentStatusLabel(String status) => switch (status) {
  'pending' => 'Pending',
  'pending_verification' => 'Pending verification',
  'funded' => 'Funded (escrow)',
  'released' => 'Released',
  'refunded' => 'Refunded',
  _ => status,
};

/// TID sanity check. JazzCash/Easypaisa TIDs are numeric in practice,
/// but formats vary, so accept 6-30 alphanumeric characters (dashes
/// allowed) and reject anything with spaces or symbols. The admin
/// still verifies the TID against the actual account before funding.
bool isValidTid(String tid) {
  final value = tid.trim();
  return RegExp(r'^[A-Za-z0-9-]{6,30}$').hasMatch(value);
}
