import 'package:flutter/material.dart';

import '../models/trust_tier.dart';

/// Chhota pill badge: icon + tier ka naam.
/// Example: [✔ Active Member]
class TrustBadge extends StatelessWidget {
  final TrustTier tier;
  final bool small;

  const TrustBadge({super.key, required this.tier, this.small = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 8 : 12,
        vertical: small ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: tier.softColor,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(tier.icon, size: small ? 14 : 18, color: tier.color),
          SizedBox(width: small ? 4 : 6),
          Text(
            tier.label,
            style: TextStyle(
              fontSize: small ? 11 : 13,
              fontWeight: FontWeight.w700,
              color: tier.textColor,
            ),
          ),
        ],
      ),
    );
  }
}
