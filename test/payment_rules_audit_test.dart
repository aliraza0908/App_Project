import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Rules-text guards for the 27 Dec 2026 payment audit fixes.
/// (No Firestore emulator in this repo; these pin the clauses so a
/// future rules edit cannot silently drop them.)
void main() {
  final rules = File('firestore.rules').readAsStringSync();

  test('application payment requires a TID registry claim', () {
    expect(
      rules,
      contains(
        ".data.get('applicationId', '') == applicationId",
      ),
    );
  });

  test('TID claim delete is admin only', () {
    final section = rules.substring(
      rules.indexOf('match /paymentTids/{tid}'),
      rules.indexOf('match /rollClaims/{claimId}'),
    );
    expect(section, contains('allow delete: if isAdmin();'));
    expect(section, isNot(contains('allow delete: if signedIn')));
  });

  test('order package fields are bound to the gig package', () {
    expect(rules, contains('function packageMatchesGig(pkgs)'));
    expect(rules, contains('request.resource.data.packageDeliveryDays'));
    expect(
      rules,
      contains('request.resource.data.packageName == pkgs[0].name'),
    );
    expect(
      rules,
      contains('request.resource.data.revisionsAllowed == pkgs[2].get'),
    );
  });
}
