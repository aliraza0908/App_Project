import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../data/member_directory.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/guards.dart';
import '../../../shared/widgets/pieces.dart';
import '../../payments/domain/manual_payment.dart';
import '../domain/product_logic.dart';

/// Seller level badge (New / Rising / Pro), earned from real orders.
Widget sellerLevelBadge(SellerLevel level) {
  final (icon, color) = switch (level) {
    SellerLevel.pro => (Icons.workspace_premium_rounded, Pal.gold),
    SellerLevel.rising => (Icons.trending_up_rounded, Pal.olive),
    SellerLevel.newSeller => (Icons.eco_outlined, Pal.muted),
  };
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Text(
          level.label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    ),
  );
}

Widget premiumBadge() => Container(
  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
  decoration: BoxDecoration(
    gradient: Pal.oliveGradient,
    borderRadius: BorderRadius.circular(10),
  ),
  child: const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.workspace_premium_rounded, size: 14, color: Colors.white),
      SizedBox(width: 5),
      Text(
        'Premium',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    ],
  ),
);

Widget endorsedSkillChip(String skill, String endorserName) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  decoration: BoxDecoration(
    color: Pal.olive.withValues(alpha: .14),
    borderRadius: BorderRadius.circular(10),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(Icons.verified_rounded, size: 14, color: Pal.olive),
      const SizedBox(width: 5),
      Text(
        '$skill · endorsed by $endorserName',
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    ],
  ),
);

// ---------------------------------------------------------------------
// Teacher endorsements
// ---------------------------------------------------------------------

class EndorsementsPage extends StatelessWidget {
  const EndorsementsPage({super.key});

  Future<void> _request(BuildContext context) async {
    final s = TalaashScope.of(context);
    final skillController = TextEditingController();
    TMember? teacher;
    String? error;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Request endorsement'),
          content: StreamBuilder<Map<String, Map<String, dynamic>>>(
            stream: MemberDirectory.watchProfiles(),
            builder: (context, snap) {
              final docs = snap.data ?? const {};
              // Teachers/admins only — students cannot endorse.
              final teachers = s.members
                  .where(
                    (m) =>
                        m.role == 'teacher' ||
                        m.role == 'admin' ||
                        isEndorserProfile(docs[m.uid]),
                  )
                  .toList();
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Ask a teacher to endorse one of your skills. Approved endorsements appear as badges on your profile.',
                  ),
                  const SizedBox(height: 14),
                  if (teachers.isEmpty)
                    const Text(
                      'No teacher accounts are on Talaash yet. Ask your teacher to join, then request an endorsement.',
                    )
                  else
                    DropdownButtonFormField<TMember>(
                      decoration: const InputDecoration(
                        labelText: 'Teacher / endorser',
                      ),
                      items: [
                        for (final m in teachers)
                          DropdownMenuItem(value: m, child: Text(m.name)),
                      ],
                      onChanged: (v) => setState(() {
                        teacher = v;
                        error = null;
                      }),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: skillController,
                    decoration: InputDecoration(
                      labelText: 'Skill',
                      hintText: 'e.g. Flutter development',
                      errorText: error,
                    ),
                    onChanged: (_) {
                      if (error != null) setState(() => error = null);
                    },
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final skill = skillController.text.trim();
                if (teacher == null) {
                  setState(() => error = 'Choose a teacher first.');
                  return;
                }
                if (skill.length < 2 || skill.length > 60) {
                  setState(() => error = 'Enter a skill (2–60 characters).');
                  return;
                }
                final duplicate = s.endorsements.any(
                  (e) =>
                      e.studentId == s.uid &&
                      e.endorserId == teacher!.uid &&
                      e.skill.trim().toLowerCase() == skill.toLowerCase() &&
                      e.status != 'declined',
                );
                if (duplicate) {
                  setState(
                    () => error =
                        'You already have a ${s.endorsements.firstWhere((e) => e.endorserId == teacher!.uid && e.skill.trim().toLowerCase() == skill.toLowerCase()).status} request for this skill with ${teacher!.name}.',
                  );
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Send request'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || teacher == null || !context.mounted) return;
    try {
      await s.requestEndorsement(teacher!, skillController.text);
      if (context.mounted) toast(context, 'Endorsement request sent');
    } catch (e) {
      if (context.mounted) toast(context, e.toString());
    }
  }

  Future<void> _decide(
    BuildContext context,
    TEndorsement e,
    bool approve,
  ) async {
    final s = TalaashScope.of(context);
    try {
      await s.decideEndorsement(e, approve);
      if (context.mounted) {
        toast(context, approve ? 'Skill endorsed' : 'Request declined');
      }
    } catch (err) {
      if (context.mounted) toast(context, err.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final mine = s.endorsements.where((e) => e.studentId == s.uid).toList();
    final toDecide = s.endorsements
        .where((e) => e.endorserId == s.uid && e.status == 'pending')
        .toList();
    final approved = mine.where((e) => e.status == 'approved').toList();
    return TPage(
      title: 'Skill endorsements',
      subtitle: 'Teacher-verified skills clients can trust.',
      tag: 'STUDENT / ENDORSEMENTS',
      children: [
        TCard(
          color: Pal.lilac,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified_outlined, color: Pal.purple),
                  const SizedBox(width: 9),
                  Expanded(
                    child: tTitle(
                      s.myEndorsements > 0
                          ? '${s.myEndorsements} endorsed skills'
                          : 'Endorsed skills',
                      size: 18,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              secondary(
                'Unlike self-written skills, an endorsed skill is confirmed by a teacher or admin. You cannot endorse yourself.',
              ),
              if (approved.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (final e in approved)
                      endorsedSkillChip(e.skill, e.endorserName),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              TButton(
                'Request endorsement',
                icon: Icons.school_outlined,
                onTap: () => _request(context),
              ),
            ],
          ),
        ),
        if (toDecide.isNotEmpty) ...[
          sectionHeader('Requests for you to decide'),
          for (final e in toDecide)
            TCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  tTitle('${e.studentName} · ${e.skill}', size: 17),
                  const SizedBox(height: 6),
                  secondary(
                    'Endorse only if you have seen this skill yourself.',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TButton(
                          'Endorse',
                          icon: Icons.verified_rounded,
                          onTap: () => _decide(context, e, true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TButton(
                          'Decline',
                          outline: true,
                          icon: Icons.close,
                          onTap: () => _decide(context, e, false),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
        sectionHeader('Your requests'),
        if (mine.isEmpty)
          TCard(
            child: secondary(
              'No endorsement requests yet. Request your first one above.',
            ),
          ),
        for (final e in mine)
          TCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                e.status == 'approved'
                    ? Icons.verified_rounded
                    : e.status == 'declined'
                    ? Icons.cancel_outlined
                    : Icons.hourglass_top_rounded,
                color: e.status == 'approved' ? Pal.olive : Pal.muted,
              ),
              title: Text(e.skill),
              subtitle: Text('Asked ${e.endorserName} · ${e.status}'),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------
// Premium plans (manual JazzCash/Easypaisa + admin activation)
// ---------------------------------------------------------------------

class PremiumPlansPage extends StatelessWidget {
  const PremiumPlansPage({super.key});

  Future<void> _pay(BuildContext context, TPremiumSubscription sub) async {
    final s = TalaashScope.of(context);
    final tidController = TextEditingController();
    var method = 'jazzcash';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Pay for Premium'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Send PKR ${sub.amount} to $manualPaymentNumberDisplay ($manualPaymentAccountTitle) via JazzCash or Easypaisa, then enter the Transaction ID. An admin verifies it before Premium activates — no automatic charge.',
              ),
              const SizedBox(height: 14),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'jazzcash', label: Text('JazzCash')),
                  ButtonSegment(value: 'easypaisa', label: Text('Easypaisa')),
                ],
                selected: {method},
                onSelectionChanged: (v) => setState(() => method = v.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: tidController,
                decoration: const InputDecoration(
                  labelText: 'Transaction ID (TID)',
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
              child: const Text('Submit for verification'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await s.submitPremiumPayment(
        sub,
        paymentMethod: method,
        tid: tidController.text,
      );
      if (context.mounted) {
        toast(context, 'Payment submitted — admin will verify your TID');
      }
    } catch (e) {
      if (context.mounted) toast(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TPage(
      title: 'Talaash Premium',
      subtitle: 'Stand out to clients and get matched first.',
      tag: 'PREMIUM / PLANS',
      children: [
        if (s.isPremium)
          TCard(
            color: Pal.lilac,
            child: Row(
              children: [
                const Icon(
                  Icons.workspace_premium_rounded,
                  color: Pal.gold,
                  size: 30,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      tTitle('Premium is active', size: 18),
                      secondary(
                        'Active until ${s.premiumUntil!.day}/${s.premiumUntil!.month}/${s.premiumUntil!.year}.',
                      ),
                    ],
                  ),
                ),
                premiumBadge(),
              ],
            ),
          ),
        for (final plan in premiumPlans)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: tTitle(plan.name, size: 19)),
                    tag('${plan.days} days'),
                  ],
                ),
                const SizedBox(height: 8),
                tTitle('PKR ${plan.pricePkr}', size: 26),
                const SizedBox(height: 10),
                for (final perk in plan.perks)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 17,
                          color: Pal.olive,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(perk)),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                Builder(
                  builder: (ctx) {
                    final existing = s.premiumSubscriptions.where(
                      (x) =>
                          x.planId == plan.id &&
                          (x.status == 'pending_payment' ||
                              x.status == 'pending_verification' ||
                              x.isActive),
                    );
                    final sub = existing.isEmpty ? null : existing.first;
                    if (sub != null && sub.isActive) {
                      return secondary('This plan is active on your account.');
                    }
                    if (sub != null && sub.status == 'pending_verification') {
                      return secondary(
                        'Payment submitted (TID ${sub.tid ?? ''}). Waiting for admin verification.',
                      );
                    }
                    final rejected =
                        sub != null &&
                        sub.status == 'pending_payment' &&
                        (sub.rejectionNote?.trim().isNotEmpty ?? false);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (rejected) ...[
                          secondary(
                            'Your last payment could not be verified: ${sub.rejectionNote}',
                          ),
                          const SizedBox(height: 10),
                        ],
                        TButton(
                          sub == null
                              ? 'Choose ${plan.name}'
                              : rejected
                              ? 'Pay again — PKR ${plan.pricePkr}'
                              : 'Pay PKR ${plan.pricePkr} now',
                          icon: Icons.workspace_premium_outlined,
                          onTap: () async {
                            try {
                              final started = sub ?? await s.startPremium(plan);
                              if (ctx.mounted) await _pay(ctx, started);
                            } catch (e) {
                              if (ctx.mounted) toast(ctx, e.toString());
                            }
                          },
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        TCard(
          child: secondary(
            'Payment is manual JazzCash/Easypaisa to $manualPaymentNumberDisplay ($manualPaymentAccountTitle). Premium activates only after an admin verifies your Transaction ID. Automated gateway billing will replace this when the merchant account is ready.',
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------
// Gig analytics (seller view)
// ---------------------------------------------------------------------

class GigAnalyticsPage extends StatelessWidget {
  const GigAnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final mine = s.myGigs;
    final totalViews = mine.fold(0, (a, g) => a + g.views);
    final totalApps = mine.fold(0, (a, g) => a + g.applicationsCount);
    final totalSaves = mine.fold(0, (a, g) => a + g.savesCount);
    return TPage(
      title: 'Gig analytics',
      subtitle: 'Real views, applications and saves from your gigs.',
      tag: 'STUDENT / ANALYTICS',
      children: [
        if (totalViews > 0 || totalApps > 0 || totalSaves > 0)
          Row(
            children: [
              if (totalViews > 0)
                StatTile(
                  '$totalViews',
                  'Total views',
                  icon: Icons.visibility_outlined,
                ),
              if (totalViews > 0 && (totalApps > 0 || totalSaves > 0))
                const SizedBox(width: 8),
              if (totalApps > 0)
                StatTile(
                  '$totalApps',
                  'Applications',
                  icon: Icons.send_outlined,
                ),
              if (totalApps > 0 && totalSaves > 0) const SizedBox(width: 8),
              if (totalSaves > 0)
                StatTile('$totalSaves', 'Saves', icon: Icons.bookmark_outline),
            ],
          ),
        const SizedBox(height: 4),
        Row(
          children: [
            sellerLevelBadge(s.mySellerLevel),
            const SizedBox(width: 8),
            Expanded(
              child: secondary(
                [
                  if (s.myCompletedOrders > 0)
                    '${s.myCompletedOrders} completed orders',
                  if (s.myRatingCount > 0) '${s.myRatingCount} reviews',
                  'Pro needs 10+ orders and 4.7+ rating.',
                ].join(' · '),
              ),
            ),
          ],
        ),
        space,
        if (mine.isEmpty)
          TCard(
            child: secondary(
              'You have no gigs yet. Create one in My Gigs and analytics will appear here.',
            ),
          ),
        for (final g in mine)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tTitle(g.title, size: 17),
                const SizedBox(height: 10),
                Builder(
                  builder: (_) {
                    final a = s.analyticsFor(g);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 14,
                          runSpacing: 6,
                          children: [
                            Text('👁 ${a.views} views'),
                            Text('✉ ${a.applications} applications'),
                            Text('🔖 ${a.saves} saves'),
                            Text(
                              'Conversion ${a.conversionPercent.toStringAsFixed(1)}%',
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: (a.conversionPercent / 100)
                                .clamp(0, 1)
                                .toDouble(),
                            minHeight: 8,
                            color: Pal.olive,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------
// Admin: endorsement + premium verification queue
// ---------------------------------------------------------------------

class AdminProductQueuePage extends StatelessWidget {
  const AdminProductQueuePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TPage(
      title: 'Endorsements & Premium',
      subtitle: 'Approve teacher endorsements and verify Premium payments.',
      tag: 'ADMIN / PRODUCT',
      children: [
        sectionHeader('Pending endorsements (${s.pendingEndorsements.length})'),
        if (s.pendingEndorsements.isEmpty)
          TCard(child: secondary('No pending endorsement requests.')),
        for (final e in s.pendingEndorsements)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tTitle('${e.studentName} · ${e.skill}', size: 16),
                const SizedBox(height: 6),
                secondary(
                  'Requested from ${e.endorserName}. Approve only with evidence of the skill.',
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TButton(
                        'Approve',
                        icon: Icons.verified_rounded,
                        onTap: () async {
                          try {
                            await s.decideEndorsement(e, true);
                            if (context.mounted) {
                              toast(context, 'Endorsement approved');
                            }
                          } catch (err) {
                            if (context.mounted) toast(context, err.toString());
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TButton(
                        'Decline',
                        outline: true,
                        icon: Icons.close,
                        onTap: () async {
                          try {
                            await s.decideEndorsement(e, false);
                            if (context.mounted) {
                              toast(context, 'Endorsement declined');
                            }
                          } catch (err) {
                            if (context.mounted) toast(context, err.toString());
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        sectionHeader(
          'Premium payments to verify (${s.pendingPremium.length})',
        ),
        if (s.pendingPremium.isEmpty)
          TCard(
            child: secondary('No Premium payments waiting for verification.'),
          ),
        for (final sub in s.pendingPremium)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tTitle(
                  '${premiumPlanById(sub.planId)?.name ?? sub.planId} · PKR ${sub.amount}',
                  size: 16,
                ),
                const SizedBox(height: 6),
                secondary(
                  '${manualPaymentMethodLabel(sub.paymentMethod)} · TID ${sub.tid ?? '-'} · user ${sub.userId}',
                ),
                const SizedBox(height: 6),
                secondary(
                  'Check this TID and amount in the JazzCash/Easypaisa account before activating.',
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TButton(
                        'Verify & activate',
                        icon: Icons.verified_rounded,
                        onTap: () async {
                          final ok = await confirmAction(
                            context,
                            title: 'Activate Premium?',
                            message:
                                'Only confirm if PKR ${sub.amount} with TID ${sub.tid ?? '-'} is actually in the account.',
                            confirmLabel: 'Verify & activate',
                            destructive: false,
                          );
                          if (!ok || !context.mounted) return;
                          try {
                            await s.adminActivatePremium(sub);
                            if (context.mounted) {
                              toast(context, 'Premium activated');
                            }
                          } catch (err) {
                            if (context.mounted) toast(context, err.toString());
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TButton(
                        'Reject',
                        outline: true,
                        icon: Icons.close,
                        onTap: () async {
                          final controller = TextEditingController();
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Reject Premium payment?'),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'The student will see your note and can pay again.',
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: controller,
                                    maxLines: 3,
                                    decoration: const InputDecoration(
                                      labelText: 'Note for the student',
                                      hintText:
                                          'e.g. TID does not match our records',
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
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.red.shade600,
                                  ),
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Reject payment'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true || !context.mounted) return;
                          try {
                            await s.adminRejectPremium(sub, controller.text);
                            if (context.mounted) {
                              toast(context, 'Premium payment rejected');
                            }
                          } catch (err) {
                            if (context.mounted) toast(context, err.toString());
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Milestones panel shown inside order chat / hiring workspace.
class MilestonesPanel extends StatelessWidget {
  const MilestonesPanel({
    super.key,
    required this.application,
    required this.otherUid,
  });
  final TApplication application;
  final String otherUid;

  Future<void> _propose(BuildContext context) async {
    final s = TalaashScope.of(context);
    final controller = TextEditingController();
    String? error;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Propose milestone'),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(
              labelText: 'Milestone',
              hintText: 'e.g. First draft delivered',
              errorText: error,
            ),
            onChanged: (_) {
              if (error != null) setState(() => error = null);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (controller.text.trim().isEmpty) {
                  setState(() => error = 'Give the milestone a title first.');
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Propose'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await s.proposeMilestone(application, controller.text, otherUid);
      if (context.mounted) toast(context, 'Milestone proposed');
    } catch (e) {
      if (context.mounted) toast(context, e.toString());
    }
  }

  Future<void> _setStatus(
    BuildContext context,
    TMilestone m,
    String status,
  ) async {
    final s = TalaashScope.of(context);
    try {
      await s.setMilestoneStatus(application, m, status);
      if (context.mounted) toast(context, 'Milestone $status');
    } catch (e) {
      if (context.mounted) toast(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    if (application.docId != null) {
      s.watchMilestonesFor(application.docId!);
    }
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flag_outlined, color: Pal.purple),
              const SizedBox(width: 9),
              Expanded(child: tTitle('Order milestones', size: 17)),
              IconButton(
                tooltip: 'Propose milestone',
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () => _propose(context),
              ),
            ],
          ),
          if (s.milestones.isEmpty)
            secondary(
              'No milestones yet. Propose one to split the order into clear steps.',
            ),
          for (final m in s.milestones)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                m.status == 'completed'
                    ? Icons.check_circle_rounded
                    : m.status == 'declined'
                    ? Icons.cancel_outlined
                    : Icons.flag_outlined,
                color: m.status == 'completed' ? Pal.olive : Pal.muted,
              ),
              title: Text(m.title),
              subtitle: Text(
                '${milestoneStatusLabel(m.status)} · proposed by ${m.proposedByName}',
              ),
              trailing: Wrap(
                spacing: 4,
                children: [
                  if (m.status == 'proposed' && m.proposedBy != s.uid) ...[
                    IconButton(
                      tooltip: 'Accept milestone',
                      icon: const Icon(Icons.check_rounded, color: Pal.olive),
                      onPressed: () => _setStatus(context, m, 'accepted'),
                    ),
                    IconButton(
                      tooltip: 'Decline milestone',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => _setStatus(context, m, 'declined'),
                    ),
                  ],
                  if (m.status == 'accepted')
                    IconButton(
                      tooltip: 'Mark completed',
                      icon: const Icon(
                        Icons.done_all_rounded,
                        color: Pal.olive,
                      ),
                      onPressed: () => _setStatus(context, m, 'completed'),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
