import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// Button ki 3 styles:
///  filled   = green gradient (main button)
///  outlined = sirf border
///  light    = white button (dark background par)
enum AppButtonType { filled, outlined, light }

class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonType type;

  const PrimaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.type = AppButtonType.filled,
  });

  @override
  Widget build(BuildContext context) {
    final bool isFilled = type == AppButtonType.filled;
    final bool isOutlined = type == AppButtonType.outlined;
    final bool isLight = type == AppButtonType.light;
    final Color textColor = isFilled ? Colors.white : AppColors.primary;

    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          gradient: isFilled ? AppColors.accentGradient : null,
          color: isLight ? Colors.white : null,
          borderRadius: BorderRadius.circular(16),
          border: isOutlined
              ? Border.all(color: AppColors.primary, width: 1.5)
              : null,
          boxShadow: isFilled
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.28),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onPressed,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: textColor, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    text,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
