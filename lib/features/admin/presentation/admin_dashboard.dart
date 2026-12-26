import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import 'admin_activity_logs.dart';
import 'admin_data_center.dart';
import 'admin_management_page.dart';
import 'transaction_monitoring.dart';

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final pendingVerification = s.members
        .where((m) => m.verificationStatus == 'pending' && !m.verified)
        .length;
    Widget tile(
      String title,
      String subtitle,
      IconData icon,
      String route, {
      WidgetBuilder? page,
    }) => TCard(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: Pal.tealDeep, size: 28),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => page != null
            ? Navigator.of(context).push(MaterialPageRoute(builder: page))
            : Nav.go(context, route),
      ),
    );
    final openReports = s.reports.where((r) => !r.resolved).length;
    // Zero counts stay hidden.
    final stats = <Widget>[
      if (s.members.isNotEmpty)
        StatTile('${s.members.length}', 'Members', icon: Icons.people_outline),
      if (s.posts.isNotEmpty)
        StatTile('${s.posts.length}', 'Posts', icon: Icons.article_outlined),
      if (s.projects.isNotEmpty)
        StatTile('${s.projects.length}', 'Projects', icon: Icons.work_outline),
      if (openReports > 0)
        StatTile('$openReports', 'Open reports', icon: Icons.flag_outlined),
      if (s.pendingVerificationPayments.isNotEmpty)
        StatTile(
          '${s.pendingVerificationPayments.length}',
          'Payments to verify',
          icon: Icons.verified_outlined,
        ),
      if (pendingVerification > 0)
        StatTile(
          '$pendingVerification',
          'Verification requests',
          icon: Icons.badge_outlined,
        ),
    ];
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
        for (var i = 0; i < stats.length; i += 2)
          Row(
            children: [
              stats[i],
              if (i + 1 < stats.length) ...[
                const SizedBox(width: 8),
                stats[i + 1],
              ] else
                const Spacer(),
            ],
          ),
        sectionHeader('Admin tools'),
        tile(
          'Verify payments',
          s.pendingVerificationPayments.isEmpty
              ? 'JazzCash / Easypaisa TID queue'
              : '${s.pendingVerificationPayments.length} waiting for TID verification',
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
          pendingVerification == 0
              ? 'Members, verification and bans'
              : '$pendingVerification verification request${pendingVerification == 1 ? '' : 's'} pending',
          Icons.people_outline,
          'users_management',
        ),
        tile(
          'Review posts',
          s.posts.isEmpty
              ? 'Community posts'
              : '${s.posts.length} posts on the platform',
          Icons.article_outlined,
          'posts_moderation',
        ),
        tile(
          'Project moderation',
          s.projects.isEmpty
              ? 'Client project briefs'
              : '${s.projects.length} projects on the platform',
          Icons.work_outline,
          'projects_moderation',
        ),
        tile(
          'Safety reports',
          openReports == 0
              ? 'User safety reports'
              : '$openReports open reports',
          Icons.flag_outlined,
          'reports_center',
        ),
        tile(
          'Transaction monitoring',
          'Every escrow, payout and payment state',
          Icons.receipt_long_outlined,
          '',
          page: (_) => const AdminGuard(child: TransactionMonitoringPage()),
        ),
        tile(
          'Admin activity log',
          'Bans, moderation and payment decisions on record',
          Icons.history_outlined,
          '',
          page: (_) => const AdminGuard(child: AdminActivityLogsPage()),
        ),
        tile(
          'Data center',
          'Users, applications, opportunities, exports and audit',
          Icons.storage_outlined,
          '',
          page: (_) => const AdminGuard(child: AdminDataCenterPage()),
        ),
        tile(
          'Admins',
          'Add or remove admins and set permissions (super admin)',
          Icons.admin_panel_settings_outlined,
          '',
          page: (_) => const AdminGuard(child: AdminManagementPage()),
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
