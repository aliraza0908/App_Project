import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/member_tile.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class ShortlistedTalentPage extends StatelessWidget {
  const ShortlistedTalentPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final saved = s.members.where((m) => m.shortlisted).toList();
    return TPage(
      title: 'Your shortlist',
      subtitle: 'Compare profiles before reaching out.',
      tag: 'CLIENT / SHORTLIST',
      children: [
        for (final m in saved)
          MemberTile(
            member: m,
            trailing: IconButton(
              tooltip: 'Remove from shortlist',
              onPressed: () => s.toggleShortlist(m),
              icon: const Icon(Icons.bookmark_remove_outlined),
            ),
          ),
        if (saved.isEmpty)
          EmptyState(
            icon: Icons.bookmark_border_rounded,
            title: 'Your shortlist is empty',
            message: 'Browse talent and shortlist profiles you like.',
            ctaLabel: 'Search talent',
            onCta: () => Nav.go(context, 'talent_search'),
          ),
        TButton(
          'Find talent',
          onTap: () => Nav.go(context, 'talent_search'),
          icon: Icons.search,
        ),
      ],
    );
  }
}
