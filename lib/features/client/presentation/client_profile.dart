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
      title: 'My company page',
      subtitle: 'This is how students see your company on Talaash.',
      tag: 'COMPANY / PROFILE',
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
              tTitle(s.companyDisplayNameValue, size: 26),
              secondary(s.email),
              space,
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 7,
                runSpacing: 7,
                children: [
                  tag('Company'),
                  if (s.businessType.trim().isNotEmpty)
                    tag(s.businessType.trim()),
                  if (s.industry.trim().isNotEmpty) tag(s.industry.trim()),
                  if (s.city.trim().isNotEmpty) tag(s.city.trim()),
                  tag(
                    s.myFollowers == 1
                        ? '1 follower'
                        : '${s.myFollowers} followers',
                  ),
                ],
              ),
              // Real count only, below the identity header; hidden at zero.
              if (s.myProfileViews > 0) ...[
                space,
                secondary('${s.myProfileViews} profile views'),
              ],
            ],
          ),
        ),
        if (s.about.trim().isNotEmpty)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tTitle('About'),
                space,
                secondary(s.about),
              ],
            ),
          ),
        TButton(
          'View public company page',
          icon: Icons.business_outlined,
          onTap: () {
            s.activeMemberId = null;
            Nav.go(context, 'company_page');
          },
        ),
        space,
        TButton(
          'Edit company page',
          icon: Icons.edit_outlined,
          onTap: () => Nav.go(context, 'edit_profile'),
        ),
        space,
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tTitle('What you can do'),
              space,
              secondary(
                'Post opportunities and updates — your followers are notified. Shortlist students, review applicants and start conversations.',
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
