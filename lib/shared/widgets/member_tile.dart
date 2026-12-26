import 'package:flutter/material.dart';

import '../../core/router.dart';
import '../../core/theme.dart';
import '../../data/store.dart';
import 'pieces.dart';

/// Honest member card used by People, Talent search and Shortlist:
/// the whole card opens the profile, zero rate / unknown semester are
/// hidden instead of shown as fake numbers, and the subtitle uses the
/// real headline/skills from the profile document when loaded.
class MemberTile extends StatelessWidget {
  const MemberTile({super.key, required this.member, this.doc, this.trailing});

  final TMember member;

  /// Live users/{uid} document when loaded (role, headline, semester…).
  final Map<String, dynamic>? doc;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final m = member;
    final headline = (doc?['headline'] as String?)?.trim() ?? '';
    final skills = (doc?['skills'] as String?)?.trim() ?? '';
    final subtitle = headline.isNotEmpty
        ? headline
        : skills.isNotEmpty
        ? skills
        : m.skill;
    final semester = doc == null
        ? (m.semester > 0 ? m.semester : null)
        : (doc!['semester'] as num?)?.toInt();
    final rate = doc == null
        ? m.rate
        : ((doc!['rate'] as num?)?.toInt() ?? m.rate);
    final meta = <String>[
      if (subtitle.isNotEmpty) subtitle,
      if (semester != null && semester > 0) 'Semester $semester',
      m.sellerLevel.label,
      if (m.premium) 'Premium',
      if (m.followers > 0) '${m.followers} followers',
    ].join(' · ');
    return TCard(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          s.activeMemberId = m.id;
          Nav.go(context, 'talent_profile');
        },
        child: Row(
          children: [
            avatar(m.name, photoUrl: m.photoUrl),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          m.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (m.verified) ...[
                        const SizedBox(width: 5),
                        verifiedTick(),
                      ],
                    ],
                  ),
                  if (meta.isNotEmpty) secondary(meta),
                  if (m.ratingCount > 0)
                    Row(
                      children: [
                        ratingStars(m.ratingAverage, size: 15),
                        const SizedBox(width: 6),
                        Text(
                          '${m.ratingAverage.toStringAsFixed(1)} (${m.ratingCount})',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  if (rate > 0)
                    Text(
                      'From PKR $rate',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Pal.tealDeep,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                ],
              ),
            ),
            trailing ?? const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
