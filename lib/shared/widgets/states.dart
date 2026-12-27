import 'package:flutter/material.dart';
import '../../core/theme.dart';
import 'pieces.dart';

/// Empty state with illustration-style icon, helpful text and optional
/// call-to-action. Used on every list screen instead of plain text.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.ctaLabel,
    this.onCta,
  });
  final IconData icon;
  final String title;
  final String message;
  final String? ctaLabel;
  final VoidCallback? onCta;

  @override
  Widget build(BuildContext context) {
    return TCard(
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: context.lilacColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 36, color: Pal.purple),
          ),
          const SizedBox(height: 16),
          tTitle(title, size: 19),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.mutedColor, height: 1.5),
          ),
          if (ctaLabel != null && onCta != null) ...[
            const SizedBox(height: 16),
            TButton(
              ctaLabel!,
              onTap: onCta!,
              icon: Icons.arrow_forward_rounded,
            ),
          ],
        ],
      ),
    );
  }
}

/// Shimmering skeleton placeholders shown while Firestore data loads.
class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key, this.count = 3});
  final int count;
  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final base = context.isDark ? Pal.darkCard : const Color(0xFFDCE7F3);
        final highlight = context.isDark
            ? Pal.darkLilac
            : const Color(0xFFF4F9FC);
        final color = Color.lerp(base, highlight, _controller.value)!;
        Widget bar(double width, double height) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
          ),
        );
        return Column(
          children: [
            for (var i = 0; i < widget.count; i++)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius: BorderRadius.circular(23),
                  border: Border.all(color: context.lineColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(radius: 20, backgroundColor: color),
                        const SizedBox(width: 12),
                        bar(120, 14),
                      ],
                    ),
                    const SizedBox(height: 16),
                    bar(double.infinity, 14),
                    const SizedBox(height: 9),
                    bar(210, 14),
                    const SizedBox(height: 9),
                    bar(150, 14),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
