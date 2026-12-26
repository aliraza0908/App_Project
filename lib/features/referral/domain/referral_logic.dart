/// Referral rules — mirrors web lib/referral.ts. Rewards are badges
/// and Premium days only, never a cash promise.
class ReferralMilestone {
  const ReferralMilestone(this.verified, this.badge, this.premiumDays);
  final int verified;
  final String badge;
  final int premiumDays;
}

const referralMilestones = <ReferralMilestone>[
  ReferralMilestone(1, 'Supporter', 0),
  ReferralMilestone(3, 'Connector', 7),
  ReferralMilestone(5, 'Ambassador', 14),
  ReferralMilestone(10, 'Champion', 30),
  ReferralMilestone(25, 'Campus Star', 60),
];

String normalizeReferralCode(String? raw) =>
    (raw ?? '').trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

bool isReferralCode(String? raw) =>
    RegExp(r'^[A-Z0-9]{6,16}$').hasMatch(normalizeReferralCode(raw));

ReferralMilestone? milestoneFor(int verified) {
  ReferralMilestone? hit;
  for (final m in referralMilestones) {
    if (verified >= m.verified) hit = m;
  }
  return hit;
}

ReferralMilestone? nextMilestone(int verified) {
  for (final m in referralMilestones) {
    if (verified < m.verified) return m;
  }
  return null;
}

int premiumDaysFor(int verified) => referralMilestones
    .where((m) => verified >= m.verified)
    .fold(0, (sum, m) => sum + m.premiumDays);

/// Anti-fake flags. Flagged referrals earn nothing until admin clears.
List<String> referralFlags({
  bool sameRollAsReferrer = false,
  bool sameDeviceAsReferrer = false,
  int sharedDeviceCount = 0,
  bool sameIpAsReferrer = false,
  int sharedIpCount = 0,
  bool emailLocalMatchesReferrer = false,
}) {
  final flags = <String>[];
  if (sameRollAsReferrer) flags.add('same_roll_number');
  if (sameDeviceAsReferrer) flags.add('same_device_as_referrer');
  if (sharedDeviceCount >= 2) flags.add('device_used_for_multiple_signups');
  if (sameIpAsReferrer && sharedIpCount >= 3) {
    flags.add('many_signups_same_network');
  }
  if (emailLocalMatchesReferrer) flags.add('similar_email');
  return flags;
}

String referralLink(String code) =>
    'https://talaash.microx.tech/r/${normalizeReferralCode(code)}';

String whatsappShareUrl(String code) {
  final text = Uri.encodeComponent(
    'Hi! I am on Talaash — verified scholarships, internships and first '
    'jobs for Pakistani students, and you can apply with your profile. '
    'Join with my invite link: ${referralLink(code)}',
  );
  return 'https://wa.me/?text=$text';
}
