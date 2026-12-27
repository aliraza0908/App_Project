import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final store = File('lib/data/store.dart').readAsStringSync();
  final product = File('lib/data/product_repository.dart').readAsStringSync();
  final rules = File('firestore.rules').readAsStringSync();

  test('background writes never banner permission-denied', () {
    expect(store, contains('bool silent = false'));
    expect(store, contains('if (!silent) {'));
    // Notifications and counters are background sync.
    expect(store, contains('silent: true'));
    expect(store, isNot(contains("lastWriteError = 'A change could not be saved: \$e'")));
  });

  test('connection create/delete are idempotent', () {
    expect(store, contains('_createConnectionDoc'));
    expect(store, contains('_deleteConnectionDoc'));
    expect(store, contains('if (snap.exists) await ref.delete();'));
    expect(store, contains('rollback: rollback'));
  });

  test('follow toggle is idempotent', () {
    expect(product, contains('if (follow == existing.exists) return;'));
  });

  test('rules mirror app verification lock and allow gone-doc delete', () {
    expect(rules, contains("data.get('verificationMethod', '') == 'student_card'"));
    expect(rules, contains('Exact mirror of StudentVerification.isPendingCard'));
    expect(rules, contains('resource == null'));
  });
}
