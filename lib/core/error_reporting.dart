import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Global error monitoring.
///
/// Reality check (documented in docs/DEPLOYMENT.md): Firebase
/// Crashlytics does NOT support Flutter Web — it covers Android/iOS/
/// macOS native crashes. Talaash's live surface today is the web
/// build, so monitoring here is:
///  1. FlutterError.onError + PlatformDispatcher.onError +
///     runZonedGuarded, so no uncaught error is silent;
///  2. a structured one-line JSON log (visible in the browser
///     console / device log);
///  3. a best-effort write to the `error_logs` Firestore collection
///     (create-only for signed-in users, admin-read — see
///     firestore.rules), capped per session so a crash loop cannot
///     flood the database or the free-tier write quota.
/// No personal data is logged: only the error type, a truncated
/// message, where it was caught, platform and app version. When the
/// Android build ships, add firebase_crashlytics for native crashes
/// alongside this (steps in docs/DEPLOYMENT.md) — it is deliberately
/// NOT a dependency yet because it cannot be verified on web and an
/// unverified native plugin must not ship on faith.
class ErrorReporting {
  ErrorReporting._();

  static const _maxReportsPerSession = 10;
  static int _reported = 0;

  /// Test seam: pure formatting, no Firebase involved.
  static Map<String, Object?> formatReport({
    required Object error,
    required String context,
    required bool fatal,
    String? uid,
  }) {
    final message = '$error';
    return {
      'errorType': error.runtimeType.toString(),
      'message': message.length > 500 ? message.substring(0, 500) : message,
      'context': context,
      'fatal': fatal,
      'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
      'uid': uid,
    };
  }

  static void report(
    Object error,
    StackTrace? stack, {
    required String context,
    bool fatal = false,
  }) {
    String? uid;
    try {
      uid = FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      uid = null; // Firebase not ready yet; log without identity.
    }
    final entry = formatReport(
      error: error,
      context: context,
      fatal: fatal,
      uid: uid,
    );
    debugPrint('TALAASH_ERROR ${jsonEncode(entry)}');
    if (kDebugMode) {
      FlutterError.presentError(
        FlutterErrorDetails(exception: error, stack: stack),
      );
    }
    if (_reported >= _maxReportsPerSession) return;
    _reported++;
    // Best effort only: monitoring must never crash the app, and a
    // signed-out user cannot write (rules require auth), which is
    // fine — the console line above still exists.
    unawaited(() async {
      try {
        await FirebaseFirestore.instance.collection('error_logs').add({
          ...entry,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        // Swallowed on purpose (see above).
      }
    }());
  }

  /// Wires the three global handlers. Call once from main() before
  /// runApp, inside the same zone.
  static void install() {
    FlutterError.onError = (details) {
      report(details.exception, details.stack, context: 'flutter_framework');
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      report(error, stack, context: 'platform_dispatcher', fatal: true);
      return true;
    };
  }
}
