import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/data/store.dart';
import 'package:talaash_app/features/product/domain/product_logic.dart';

void main() {
  group('application payer/seller roles', () {
    test('gig: applicant (buyer) pays, owner is seller', () {
      expect(
        applicationPayerId(
          targetType: 'gig',
          applicantId: 'buyer',
          ownerId: 'seller',
        ),
        'buyer',
      );
      expect(
        applicationSellerId(
          targetType: 'gig',
          applicantId: 'buyer',
          ownerId: 'seller',
        ),
        'seller',
      );
    });
    test('project: owner (client) pays, applicant is seller', () {
      expect(
        applicationPayerId(
          targetType: 'project',
          applicantId: 'student',
          ownerId: 'client',
        ),
        'client',
      );
      expect(
        applicationSellerId(
          targetType: 'project',
          applicantId: 'student',
          ownerId: 'client',
        ),
        'student',
      );
    });
  });

  group('gated status transitions', () {
    bool t(String from, String to, [String pay = 'pending']) =>
        canTransitionApplicationStatus(from, to, paymentStatus: pay);
    test('happy path Pending->Shortlisted->Accepted->Completed(funded)', () {
      expect(t('Pending', 'Shortlisted'), isTrue);
      expect(t('Shortlisted', 'Accepted'), isTrue);
      expect(t('Accepted', 'Completed', 'funded'), isTrue);
      expect(t('Accepted', 'Completed', 'released'), isTrue);
    });
    test('no skipping and Completed needs escrow', () {
      expect(t('Pending', 'Accepted'), isFalse);
      expect(t('Pending', 'Completed', 'funded'), isFalse);
      expect(t('Accepted', 'Completed'), isFalse);
      expect(t('Accepted', 'Completed', 'pending_verification'), isFalse);
    });
    test('rejected/withdrawn/completed are terminal', () {
      expect(t('Rejected', 'Shortlisted'), isFalse);
      expect(t('Withdrawn', 'Pending'), isFalse);
      expect(t('Completed', 'Rejected', 'released'), isFalse);
      expect(t('Pending', 'Withdrawn'), isTrue);
      expect(t('Shortlisted', 'Withdrawn'), isTrue);
      expect(t('Accepted', 'Withdrawn', 'funded'), isFalse);
    });
    test('reject after funding is blocked (refund path instead)', () {
      expect(t('Accepted', 'Rejected'), isTrue);
      expect(t('Accepted', 'Rejected', 'funded'), isFalse);
    });
  });

  test('premium perks advertise only real badge benefits', () {
    final perks = premiumPlans.expand((p) => p.perks).join(' ').toLowerCase();
    expect(perks, contains('badge'));
    expect(perks, isNot(contains('matching')));
    expect(perks, isNot(contains('escrow fee')));
    expect(perks, isNot(contains('boost')));
    expect(perks, isNot(contains('early access')));
    expect(perks, isNot(contains('featured')));
  });

  test('store lookups return null for missing ids, never first item', () {
    final store = TalaashStore();
    store.createGig(
      'Flutter UI',
      'Development',
      12000,
      'A gig description with length',
    );
    store.createPost('Hello', 'Update');
    expect(store.gig(999999), isNull);
    expect(store.post(999999), isNull);
    expect(store.project(999999), isNull);
    expect(store.member(999999), isNull);
    expect(store.gig(null), isNull);
    store.dispose();
  });

  test('normalizePkMobile accepts local and +92 forms only', () {
    expect(normalizePkMobile('0333-6868936'), '03336868936');
    expect(normalizePkMobile('+92 333 6868936'), '03336868936');
    expect(normalizePkMobile('923336868936'), '03336868936');
    expect(normalizePkMobile('12345'), isNull);
    expect(normalizePkMobile(''), isNull);
    expect(normalizePkMobile('02134567890'), isNull);
  });

  test(
    'submitReview throws instead of fake success when not completed',
    () async {
      final store = TalaashStore();
      final a = TApplication(1, 0, 'hi', status: 'Accepted', docId: 'x');
      await expectLater(store.submitReview(a, 5, ''), throwsA(anything));
      store.dispose();
    },
  );

  test(
    'updateApplication rejects invalid transition without changing state',
    () async {
      final store = TalaashStore();
      final a = TApplication(1, 0, 'hi', status: 'Pending');
      expect(await store.updateApplication(a, 'Completed'), isFalse);
      expect(a.status, 'Pending');
      expect(store.lastWriteError, isNotNull);
      expect(await store.updateApplication(a, 'Shortlisted'), isTrue);
      expect(a.status, 'Shortlisted');
      store.dispose();
    },
  );
}
