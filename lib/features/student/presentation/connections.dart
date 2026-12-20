import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/member_tile.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class ConnectionsPage extends StatelessWidget {
  const ConnectionsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final connected = s.members.where((m) => m.connected).toList();
    return TPage(
      title: 'My connections',
      subtitle: 'People who are part of your network.',
      tag: 'STUDENT / CONNECTIONS',
      children: [
        if (connected.isNotEmpty)
          sectionHeader('${connected.length} connected'),
        for (final m in connected)
          MemberTile(
            member: m,
            trailing: IconButton(
              tooltip: 'Remove connection',
              onPressed: () => s.toggleConnection(m),
              icon: const Icon(Icons.person_remove_outlined),
            ),
          ),
        if (connected.isEmpty)
          EmptyState(
            icon: Icons.people_outline,
            title: 'No connections yet',
            message: 'Discover people and connect to build your network.',
            ctaLabel: 'Discover people',
            onCta: () => Nav.go(context, 'people_discovery'),
          ),
        TButton(
          'Find people',
          icon: Icons.search,
          onTap: () => Nav.go(context, 'people_discovery'),
        ),
      ],
    );
  }
}
