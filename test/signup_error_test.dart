import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/auth/data/datasources/firebase_auth_datasource.dart';
import 'package:talaash_app/features/auth/data/repositories/auth_repository_impl.dart';

/// Regression tests for the 21 Dec 2026 live sign-up bug: a brand-new
/// email was told "already registered" because the verification
/// email threw UNAUTHORIZED_DOMAIN (continue-URL domain not yet
/// authorized) AFTER the Auth account was created, and the retry
/// then genuinely hit email-already-in-use.
void main() {
  group('continue-URL domain errors trigger the no-URL retry', () {
    test('unauthorized-domain (the live web code) is matched', () {
      expect(
        FirebaseAuthDatasource.isContinueUriProblem('unauthorized-domain'),
        isTrue,
      );
    });

    test('continue-uri spellings are matched', () {
      for (final code in [
        'unauthorized-continue-uri',
        'invalid-continue-uri',
        'missing-continue-uri',
      ]) {
        expect(
          FirebaseAuthDatasource.isContinueUriProblem(code),
          isTrue,
          reason: code,
        );
      }
    });

    test('unrelated errors are not retried without the URL', () {
      for (final code in [
        'email-already-in-use',
        'weak-password',
        'too-many-requests',
        'network-request-failed',
        'invalid-email',
      ]) {
        expect(
          FirebaseAuthDatasource.isContinueUriProblem(code),
          isFalse,
          reason: code,
        );
      }
    });
  });

  group('auth error messages name the real cause', () {
    String msg(String code) =>
        AuthRepositoryImpl.message(FirebaseAuthException(code: code));

    test('only email-already-in-use says already registered', () {
      expect(msg('email-already-in-use'), contains('already registered'));
      for (final code in [
        'unauthorized-domain',
        'operation-not-allowed',
        'weak-password',
        'invalid-email',
        'network-request-failed',
        'too-many-requests',
      ]) {
        expect(msg(code), isNot(contains('already registered')), reason: code);
      }
    });

    test('unauthorized-domain explains the domain problem', () {
      expect(msg('unauthorized-domain'), contains('not authorized'));
    });

    test('unknown codes are shown for diagnosis, not hidden', () {
      expect(msg('some-new-code'), contains('some-new-code'));
    });
  });
}
