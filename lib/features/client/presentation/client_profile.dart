import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class ClientProfilePage extends StatelessWidget {
  const ClientProfilePage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TPage(
      title: 'Client profile',
      subtitle: 'A transparent presence builds confidence.',
      tag: 'CLIENT / PROFILE',
      children: [
        TCard(
          color: Pal.lilac,
          child: Column(
            children: [
              avatar(
                s.name,
                radius: 44,
                photoUrl: s.photoUrl.isEmpty ? null : s.photoUrl,
              ),
              space,
              tTitle(s.name, size: 26),
              secondary(s.email),
              space,
              tag('Hiring partner'),
            ],
          ),
        ),
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tTitle('What you can do'),
              space,
              secondary(
                'Post opportunities, shortlist students, review applicants and start conversations.',
              ),
            ],
          ),
        ),
        TButton('Manage projects', onTap: () => Nav.go(context, 'my_projects')),
        space,
        TButton(
          'Settings',
          outline: true,
          onTap: () => Nav.go(context, 'settings'),
        ),
      ],
    );
  }
}
