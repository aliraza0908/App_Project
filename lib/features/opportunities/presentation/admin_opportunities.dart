import 'package:flutter/material.dart';

import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../admin/presentation/admin_log.dart';
import '../../admin/presentation/ban_actions.dart';
import '../data/opportunity_repository.dart';
import '../domain/opportunity.dart';
import 'opportunities_page.dart';
import 'opportunity_form.dart';
import 'opportunity_widgets.dart';

/// Admin moderation for opportunities: approve company posts before
/// they go public, reject/remove fakes, ban the poster, and add
/// real verified opportunities manually (source link required).
/// Expired listings stay visible here with an Expired badge even
/// though students no longer see them.
class AdminOpportunitiesPage extends StatefulWidget {
  const AdminOpportunitiesPage({super.key});
  @override
  State<AdminOpportunitiesPage> createState() => _AdminOpportunitiesPageState();
}

class _AdminOpportunitiesPageState extends State<AdminOpportunitiesPage> {
  String _filter = 'pending';
  final _repo = OpportunityRepository();

  bool _matches(Opportunity o) {
    final expired = o.isExpiredAt(DateTime.now());
    return switch (_filter) {
      'all' => true,
      'expired' => expired && o.status == 'approved',
      _ => o.status == _filter,
    };
  }

  Future<void> _moderate(Opportunity o, String status) async {
    final s = TalaashScope.of(context);
    if (s.uid == null) {
      toast(context, 'Please sign in again as an admin.');
      return;
    }
    var reason = '';
    if (status != 'approved') {
      final controller = TextEditingController();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            status == 'rejected'
                ? 'Reject this listing?'
                : 'Remove this listing?',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                status == 'rejected'
                    ? 'It stays invisible to students. The poster '
                          'reads your reason and can post again.'
                    : 'Students will no longer see it or be able '
                          'to apply.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  labelText: 'Reason',
                  hintText: 'e.g. Asks applicants to pay a fee',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(status == 'rejected' ? 'Reject' : 'Remove'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      reason = controller.text.trim();
    } else {
      final ok = await confirmAction(
        context,
        title: 'Approve and publish?',
        message:
            '"${o.title}" by ${o.organization} becomes visible to '
            'students until ${formatDeadline(o.deadline)}. Only '
            'approve listings you have verified are real.',
        confirmLabel: 'Approve',
        destructive: false,
      );
      if (!ok || !mounted) return;
    }
    try {
      await _repo.moderate(
        id: o.id,
        adminId: s.uid!,
        status: status,
        reason: reason,
      );
      await AdminLog.record(
        action: switch (status) {
          'approved' => 'approve_opportunity',
          'rejected' => 'reject_opportunity',
          _ => 'remove_opportunity',
        },
        targetType: 'opportunity',
        targetId: o.id,
        details:
            '${o.title} — ${o.organization}'
            '${reason.isEmpty ? '' : ' — $reason'}',
      );
      if (mounted) {
        toast(context, switch (status) {
          'approved' => 'Opportunity approved and published',
          'rejected' => 'Opportunity rejected',
          _ => 'Opportunity removed',
        });
      }
    } catch (_) {
      if (mounted) {
        toast(context, 'Could not update this listing. Try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return TPage(
      title: 'Opportunity moderation',
      subtitle:
          'Company listings wait here for approval. Nothing reaches '
          'students until you approve it.',
      tag: 'ADMIN / OPPORTUNITIES',
      children: [
        neverPayBanner(),
        TButton(
          'Add verified opportunity',
          icon: Icons.verified_outlined,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const OpportunityFormPage(adminMode: true),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in const [
              ('pending', 'Pending approval'),
              ('approved', 'Live'),
              ('expired', 'Expired'),
              ('rejected', 'Rejected'),
              ('removed', 'Removed'),
              ('all', 'All'),
            ])
              ChoiceChip(
                label: Text(entry.$2),
                selected: _filter == entry.$1,
                onSelected: (_) => setState(() => _filter = entry.$1),
              ),
          ],
        ),
        const SizedBox(height: 16),
        StreamBuilder<List<Opportunity>>(
          stream: _repo.watchAllForAdmin(),
          builder: (context, snapshot) {
            final visible = (snapshot.data ?? const <Opportunity>[])
                .where(_matches)
                .toList();
            return opportunityStreamBody<List<Opportunity>>(
              snapshot: snapshot,
              emptyMessage: _filter == 'pending'
                  ? 'Nothing waiting for approval. New company '
                        'listings appear here first.'
                  : 'No opportunities in this state.',
              isEmpty: (_) => visible.isEmpty,
              children: (_) => [
                for (final o in visible)
                  OpportunityCard(
                    opportunity: o,
                    showCount: true,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => OpportunityDetailPage(opportunity: o),
                      ),
                    ),
                    footer: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        secondary(
                          'Posted by ${o.ownerName.isEmpty ? o.ownerId : o.ownerName}'
                          '${o.postedByAdmin ? ' (admin-added verified)' : ''}'
                          '${o.sourceUrl.isEmpty ? ' · no source link' : ' · source: ${o.sourceUrl}'}',
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 4,
                          children: [
                            if (o.status == 'pending') ...[
                              TextButton.icon(
                                onPressed: () => _moderate(o, 'approved'),
                                icon: const Icon(
                                  Icons.check_circle_outline,
                                  size: 17,
                                ),
                                label: const Text('Approve'),
                              ),
                              TextButton.icon(
                                onPressed: () => _moderate(o, 'rejected'),
                                icon: const Icon(
                                  Icons.block_outlined,
                                  size: 17,
                                ),
                                label: const Text('Reject'),
                              ),
                            ],
                            if (o.status == 'approved')
                              TextButton.icon(
                                onPressed: () => _moderate(o, 'removed'),
                                icon: const Icon(
                                  Icons.remove_circle_outline,
                                  size: 17,
                                ),
                                label: const Text('Remove'),
                              ),
                            if (!o.postedByAdmin)
                              TextButton.icon(
                                onPressed: () => setUserBanned(
                                  context,
                                  uid: o.ownerId,
                                  name: o.ownerName.isEmpty
                                      ? o.organization
                                      : o.ownerName,
                                  banned: true,
                                ),
                                icon: const Icon(
                                  Icons.gavel_outlined,
                                  size: 17,
                                ),
                                label: const Text('Ban poster'),
                              ),
                          ],
                        ),
                        if (o.applicationsCount > 0) ...[
                          const SizedBox(height: 8),
                          StreamBuilder<List<Map<String, dynamic>>>(
                            stream: _repo.watchApplicationsForOpportunity(o.id),
                            builder: (context, apps) {
                              if (!apps.hasData) {
                                return secondary('Loading applications…');
                              }
                              return OpportunityApplicants(
                                opportunity: o,
                                applications: apps.data!,
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
