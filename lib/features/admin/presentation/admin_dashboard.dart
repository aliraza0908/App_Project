import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final pendingVerification = s.members
        .where((m) => m.verificationStatus == 'pending' && !m.verified)
        .length;
    Widget tile(String title, String subtitle, IconData icon, String route) =>
        TCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(icon, color: Pal.tealDeep, size: 28),
            title: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(subtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Nav.go(context, route),
          ),
        );
    return TPage(
      title: 'Platform overview',
      subtitle: 'A safer, healthier community starts here.',
      tag: 'ADMIN / DASHBOARD',
      children: [
        HeroBanner(
          heading: 'Talaash control center.',
          caption:
              'Review activity, reports and community health in one place.',
          cta: 'Open reports',
          onTap: () => Nav.go(context, 'reports_center'),
        ),
        Row(
          children: [
            StatTile(
              '${s.members.length}',
              'Members',
              icon: Icons.people_outline,
            ),
            const SizedBox(width: 8),
            StatTile(
              '${s.posts.length}',
              'Posts',
              icon: Icons.article_outlined,
            ),
          ],
        ),
        Row(
          children: [
            StatTile(
              '${s.projects.length}',
              'Projects',
              icon: Icons.work_outline,
            ),
            const SizedBox(width: 8),
            StatTile(
              '${s.reports.where((r) => !r.resolved).length}',
              'Open reports',
              icon: Icons.flag_outlined,
            ),
          ],
        ),
        Row(
          children: [
            StatTile(
              '${s.pendingVerificationPayments.length}',
              'Payments to verify',
              icon: Icons.verified_outlined,
            ),
            const SizedBox(width: 8),
            StatTile(
              '$pendingVerification',
              'Verification requests',
              icon: Icons.badge_outlined,
            ),
          ],
        ),
        sectionHeader('Admin tools'),
        tile(
          'Verify payments',
          '${s.pendingVerificationPayments.length} waiting for TID verification',
          Icons.verified_outlined,
          'payment_verification',
        ),
        tile(
          'Endorsements & Premium',
          '${s.pendingEndorsements.length} endorsements · ${s.pendingPremium.length} premium payments',
          Icons.workspace_premium_outlined,
          'admin_product_queue',
        ),
        tile(
          'Manage users',
          '$pendingVerification verification request${pendingVerification == 1 ? '' : 's'} pending',
          Icons.people_outline,
          'users_management',
        ),
        tile(
          'Review posts',
          '${s.posts.length} posts on the platform',
          Icons.article_outlined,
          'posts_moderation',
        ),
        tile(
          'Project moderation',
          '${s.projects.length} projects on the platform',
          Icons.work_outline,
          'projects_moderation',
        ),
        tile(
          'Safety reports',
          '${s.reports.where((r) => !r.resolved).length} open reports',
          Icons.flag_outlined,
          'reports_center',
        ),
        tile(
          'Platform settings',
          'Moderation and hiring switches',
          Icons.settings_outlined,
          'platform_settings',
        ),
      ],
    );
  }
}
