import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Proposal ke mutabiq 3 trust tiers:
/// New User -> Active Member (Blue Tick) -> Verified Pro (Gold Tag)
enum TrustTier { newUser, activeMember, verifiedPro }

extension TrustTierInfo on TrustTier {
  String get label {
    switch (this) {
      case TrustTier.newUser:
        return 'New User';
      case TrustTier.activeMember:
        return 'Active Member';
      case TrustTier.verifiedPro:
        return 'Verified Pro';
    }
  }

  IconData get icon {
    switch (this) {
      case TrustTier.newUser:
        return Icons.school_rounded;
      case TrustTier.activeMember:
        return Icons.verified_rounded;
      case TrustTier.verifiedPro:
        return Icons.workspace_premium_rounded;
    }
  }

  /// Main color (icon, ring)
  Color get color {
    switch (this) {
      case TrustTier.newUser:
        return AppColors.textGrey;
      case TrustTier.activeMember:
        return AppColors.blue;
      case TrustTier.verifiedPro:
        return AppColors.gold;
    }
  }

  /// Halka background color
  Color get softColor {
    switch (this) {
      case TrustTier.newUser:
        return const Color(0xFFEAEFED);
      case TrustTier.activeMember:
        return AppColors.blueSoft;
      case TrustTier.verifiedPro:
        return AppColors.goldSoft;
    }
  }

  /// Text color (soft background par)
  Color get textColor {
    switch (this) {
      case TrustTier.newUser:
        return AppColors.textGrey;
      case TrustTier.activeMember:
        return AppColors.blueDark;
      case TrustTier.verifiedPro:
        return AppColors.goldDark;
    }
  }
}
