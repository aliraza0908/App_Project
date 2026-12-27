import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/referral/domain/referral_logic.dart';

void main() {
  group('referral milestones', () {
    test('badge by verified count', () {
      expect(milestoneFor(0), isNull);
      expect(milestoneFor(1)?.badge, 'Supporter');
      expect(milestoneFor(4)?.badge, 'Connector');
      expect(milestoneFor(25)?.badge, 'Campus Star');
      expect(nextMilestone(2)?.badge, 'Connector');
      expect(nextMilestone(25), isNull);
    });
    test('premium days accumulate, no cash', () {
      expect(premiumDaysFor(0), 0);
      expect(premiumDaysFor(3), 7);
      expect(premiumDaysFor(10), 51);
    });
  });
  group('codes and links', () {
    test('normalize and validate', () {
      expect(normalizeReferralCode(' ali-123 '), 'ALI123');
      expect(isReferralCode('ALI12345'), isTrue);
      expect(isReferralCode('ab'), isFalse);
    });
    test('link and whatsapp share', () {
      expect(
        referralLink('ali12345'),
        'https://talaash.microx.tech/r/ALI12345',
      );
      expect(whatsappShareUrl('ALI12345'), contains('wa.me'));
    });
  });
  group('anti-fake flags', () {
    test('clean referral has no flags', () {
      expect(referralFlags(), isEmpty);
      expect(referralFlags(sharedDeviceCount: 1), isEmpty);
    });
    test('same device and roll flag', () {
      expect(referralFlags(sameDeviceAsReferrer: true), [
        'same_device_as_referrer',
      ]);
      expect(
        referralFlags(
          sameRollAsReferrer: true,
          emailLocalMatchesReferrer: true,
        ),
        ['same_roll_number', 'similar_email'],
      );
    });
  });
}
