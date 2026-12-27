import 'dart:convert';
import 'package:http/http.dart' as http;
import '../domain/payment_gateway.dart';

/// Test-mode gateway: simulates escrow steps so the full flow can be
/// tried end-to-end. No real charge. Used automatically until a
/// backend URL is provided at build time:
///   flutter build apk --dart-define=STRIPE_BACKEND_URL=https://...
///   --dart-define=STRIPE_PUBLISHABLE_KEY=pk_test_...
class TestModePaymentGateway implements PaymentGateway {
  @override
  bool get isTestMode => true;
  Future<void> _simulate() =>
      Future<void>.delayed(const Duration(milliseconds: 600));
  @override
  Future<void> fundEscrow({
    required String applicationId,
    required int amountPkr,
  }) => _simulate();
  @override
  Future<void> releaseEscrow({
    required String applicationId,
    required int amountPkr,
  }) => _simulate();
  @override
  Future<void> refundEscrow({
    required String applicationId,
    required int amountPkr,
  }) => _simulate();
}

/// Stripe-ready gateway. Calls YOUR backend, which holds the Stripe
/// secret key and creates/confirms PaymentIntents (test mode first:
/// sk_test_/pk_test_). The app only ever sees the publishable key.
class StripePaymentGateway implements PaymentGateway {
  StripePaymentGateway({
    required this.backendUrl,
    required this.publishableKey,
  });
  final String backendUrl;
  final String publishableKey;

  @override
  bool get isTestMode => publishableKey.startsWith('pk_test_');

  Future<void> _call(String action, String applicationId, int amountPkr) async {
    final response = await http.post(
      Uri.parse('$backendUrl/payments/$action'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'applicationId': applicationId,
        'amountPkr': amountPkr,
        'publishableKey': publishableKey,
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PaymentException(
        'Payment $action failed (${response.statusCode}). Please try again.',
      );
    }
  }

  @override
  Future<void> fundEscrow({
    required String applicationId,
    required int amountPkr,
  }) => _call('fund', applicationId, amountPkr);
  @override
  Future<void> releaseEscrow({
    required String applicationId,
    required int amountPkr,
  }) => _call('release', applicationId, amountPkr);
  @override
  Future<void> refundEscrow({
    required String applicationId,
    required int amountPkr,
  }) => _call('refund', applicationId, amountPkr);
}

/// Automated JazzCash / Easypaisa merchant gateway (structure ready).
///
/// Real activation needs a JazzCash/Easypaisa MERCHANT account, which
/// only Ali can open with his CNIC/business documents, plus a small
/// backend holding the merchant integrity salt / hash key — secrets
/// must never ship inside the app. The backend contract mirrors the
/// Stripe one: POST {backendUrl}/payments/{fund|release|refund} with
/// {applicationId, amountPkr, method}; the backend creates the
/// merchant transaction and returns 2xx only after the provider
/// callback confirms. Until then the app uses the manual TID flow
/// (manual_payment.dart) and this class stays unused unless built with
/// --dart-define=JAZZCASH_BACKEND_URL=... (or EASYPAISA_BACKEND_URL).
class MerchantWalletGateway implements PaymentGateway {
  MerchantWalletGateway({required this.backendUrl, required this.method});
  final String backendUrl;
  final String method; // jazzcash | easypaisa

  @override
  bool get isTestMode =>
      backendUrl.contains('sandbox') || backendUrl.contains('test');

  Future<void> _call(String action, String applicationId, int amountPkr) async {
    final response = await http.post(
      Uri.parse('$backendUrl/payments/$action'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'applicationId': applicationId,
        'amountPkr': amountPkr,
        'method': method,
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PaymentException(
        'Payment $action failed (${response.statusCode}). Please try again.',
      );
    }
  }

  @override
  Future<void> fundEscrow({
    required String applicationId,
    required int amountPkr,
  }) => _call('fund', applicationId, amountPkr);
  @override
  Future<void> releaseEscrow({
    required String applicationId,
    required int amountPkr,
  }) => _call('release', applicationId, amountPkr);
  @override
  Future<void> refundEscrow({
    required String applicationId,
    required int amountPkr,
  }) => _call('refund', applicationId, amountPkr);
}

/// Picks Stripe when configured via --dart-define, else test mode.
PaymentGateway defaultPaymentGateway() {
  const backendUrl = String.fromEnvironment('STRIPE_BACKEND_URL');
  const publishableKey = String.fromEnvironment('STRIPE_PUBLISHABLE_KEY');
  if (backendUrl.isNotEmpty && publishableKey.isNotEmpty) {
    return StripePaymentGateway(
      backendUrl: backendUrl,
      publishableKey: publishableKey,
    );
  }
  return TestModePaymentGateway();
}
