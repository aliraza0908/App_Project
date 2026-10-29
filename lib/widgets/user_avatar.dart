import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../models/trust_tier.dart';

/// Gol avatar (initials) jiske charon taraf tier ka colored ring hota hai.
/// Blue ring = Active Member, Gold ring = Verified Pro.
class UserAvatar extends StatelessWidget {
  final String initials;
  final double size;
  final TrustTier tier;

  const UserAvatar({
    super.key,
    required this.initials,
    required this.tier,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: tier.color, width: 3),
      ),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppColors.accentGradient,
        ),
        alignment: Alignment.center,
        child: Text(
          initials,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: size * 0.3,
          ),
        ),
      ),
    );
  }
}
