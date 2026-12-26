import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/media.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../retention/presentation/retention_cards.dart';

class PortfolioPage extends StatelessWidget {
  const PortfolioPage({super.key});

  void _openItem(BuildContext context, TalaashStore s, String item) {
    final image = s.portfolioImages[item] ?? '';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (image.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  image,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                s.portfolioDetails[item]?.isNotEmpty == true
                    ? s.portfolioDetails[item]!
                    : 'Portfolio project',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TPage(
      title: 'Your portfolio',
      subtitle: 'Show your best work, not just your qualifications.',
      tag: 'STUDENT / SHOWCASE',
      children: [
        HeroBanner(
          heading: 'Proof of what you can create.',
          caption: 'Help future collaborators understand your strengths.',
          cta: 'Add project',
          onTap: () => Nav.go(context, 'add_portfolio_project'),
        ),
        const WeeklyShowcaseSection(),
        if (s.loading && s.portfolio.isEmpty) const SkeletonList(count: 2),
        if (!s.loading && s.portfolio.isEmpty)
          EmptyState(
            icon: Icons.collections_bookmark_outlined,
            title: 'Your portfolio is empty',
            message: 'Add your first project to showcase your work to clients.',
            ctaLabel: 'Add project',
            onCta: () => Nav.go(context, 'add_portfolio_project'),
          ),
        for (final item in s.portfolio)
          TCard(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _openItem(context, s, item),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NetworkCover(
                    category: 'Development',
                    height: 125,
                    imageUrl: s.portfolioImages[item],
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.folder_special_outlined,
                      color: Pal.olive,
                    ),
                    title: Text(item),
                    subtitle: Text(
                      s.portfolioDetails[item] ?? 'Portfolio project',
                    ),
                    trailing: IconButton(
                      tooltip: 'Delete portfolio item',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final ok = await confirmAction(
                          context,
                          title: 'Delete portfolio item?',
                          message:
                              '"$item" will be removed from your portfolio. This cannot be undone.',
                          confirmLabel: 'Delete',
                        );
                        if (ok) {
                          s.removePortfolio(item);
                          if (context.mounted) {
                            toast(context, 'Portfolio item deleted');
                          }
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
