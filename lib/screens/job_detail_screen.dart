import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_routes.dart';
import '../data/mock_data.dart';
import '../models/job.dart';
import '../models/trust_tier.dart';
import '../widgets/app_text_field.dart';
import '../widgets/primary_button.dart';

/// SCREEN 6: Job Detail
/// - Budget / deadline / proposals
/// - AI Fair-Price Advisor
/// - Milestone escrow breakdown (30 / 40 / 30)
/// - AI Scam Check
/// - Apply (proposal bottom sheet)
class JobDetailScreen extends StatefulWidget {
  final Job job;

  const JobDetailScreen({super.key, required this.job});

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  bool _saved = false;

  Job get job => widget.job;

  /// Verified Pro only job aur user Verified Pro nahi -> locked
  bool get _isLocked =>
      job.verifiedProOnly && MockData.userTier != TrustTier.verifiedPro;

  void _openApplySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ApplySheet(job: job),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _buildHeader(context),

                  // Stats card header ke upar overlap karta hai
                  Transform.translate(
                    offset: const Offset(0, -36),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _buildStatsCard(),
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: Transform.translate(
                      offset: const Offset(0, -12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_isLocked) ...[
                            _buildLockedNotice(),
                            const SizedBox(height: 20),
                          ],
                          _title('About this ${job.type.label.toLowerCase()}'),
                          const SizedBox(height: 10),
                          Text(
                            job.description,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.6,
                              color: AppColors.textGrey,
                            ),
                          ),
                          const SizedBox(height: 22),
                          _title('Skills needed'),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: job.skills
                                .map((s) => Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: AppColors.mintSoft,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        s,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ))
                                .toList(),
                          ),
                          if (job.fairMax > 0) ...[
                            const SizedBox(height: 24),
                            _buildFairPriceCard(),
                          ],
                          if (job.type == JobType.gig) ...[
                            const SizedBox(height: 24),
                            _buildMilestones(),
                          ],
                          const SizedBox(height: 24),
                          _buildScamCheck(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _buildBottomBar(),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Header
  // ---------------------------------------------------------------------
  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          12, MediaQuery.of(context).padding.top + 8, 12, 66),
      decoration: BoxDecoration(
        gradient: AppColors.mainGradient,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _circleButton(Icons.arrow_back_ios_new_rounded,
                  () => Navigator.pop(context)),
              const Spacer(),
              _circleButton(
                _saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                () => setState(() => _saved = !_saved),
              ),
              const SizedBox(width: 8),
              _circleButton(Icons.share_outlined, () {}),
            ],
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(job.icon, color: job.color, size: 30),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  job.clientName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (job.clientVerified) ...[
                                const SizedBox(width: 5),
                                const Icon(Icons.verified_rounded,
                                    size: 16, color: AppColors.gold),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Posted ${job.postedAgo}',
                            style: const TextStyle(
                                color: Colors.white60, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  job.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Stats card: Budget | Deadline | Proposals
  // ---------------------------------------------------------------------
  Widget _buildStatsCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          _stat(Icons.payments_rounded, 'Budget', job.budgetText, flex: 3),
          _divider(),
          _stat(Icons.schedule_rounded, 'Deadline', job.deadline, flex: 2),
          _divider(),
          _stat(Icons.groups_rounded, 'Proposals', '${job.proposals}', flex: 2),
        ],
      ),
    );
  }

  Widget _stat(IconData icon, String label, String value, {int flex = 1}) {
    return Expanded(
      flex: flex,
      child: Column(
        children: [
          Icon(icon, size: 20, color: AppColors.accent),
          const SizedBox(height: 6),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }

  Widget _divider() =>
      Container(width: 1, height: 44, color: AppColors.border);

  Widget _title(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
    );
  }

  // ---------------------------------------------------------------------
  // Locked notice (Verified Pro only)
  // ---------------------------------------------------------------------
  Widget _buildLockedNotice() {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, AppRoutes.trustTier),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.goldSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
        ),
        child: const Row(
          children: [
            Icon(Icons.lock_rounded, color: AppColors.goldDark),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'This post is for Verified Pro members only. '
                'Tap to see how to unlock it.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.goldDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.goldDark),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // AI Fair-Price Advisor
  // ---------------------------------------------------------------------
  Widget _buildFairPriceCard() {
    final double avg = job.budgetAverage.toDouble();
    final bool belowFair = avg < job.fairMin;
    final bool aboveFair = avg > job.fairMax;

    String verdict = 'Budget is within the fair range';
    Color verdictColor = AppColors.success;
    if (belowFair) {
      verdict = 'Budget is slightly below the fair range';
      verdictColor = AppColors.danger;
    } else if (aboveFair) {
      verdict = 'Budget is above the usual range';
      verdictColor = AppColors.success;
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: AppColors.accent),
              SizedBox(width: 8),
              Text(
                'AI Fair-Price Advisor',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Suggested range: Rs. ${Job.format(job.fairMin)} - '
            'Rs. ${Job.format(job.fairMax)}',
            style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
          ),
          const SizedBox(height: 18),

          // Range bar
          LayoutBuilder(
            builder: (context, constraints) {
              final double width = constraints.maxWidth;
              final double low = job.fairMin * 0.6;
              final double high = job.fairMax * 1.4;

              double position(double value) {
                final double fraction = (value - low) / (high - low);
                return fraction.clamp(0.0, 1.0).toDouble() * width;
              }

              final double fairStart = position(job.fairMin.toDouble());
              final double fairEnd = position(job.fairMax.toDouble());
              final double marker = position(avg);

              return SizedBox(
                width: width,
                height: 22,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Poora track
                    Positioned(
                      top: 6,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    // Fair range (green)
                    Positioned(
                      top: 6,
                      left: fairStart,
                      width: fairEnd - fairStart,
                      child: Container(
                        height: 10,
                        decoration: BoxDecoration(
                          gradient: AppColors.accentGradient,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    // Client budget marker
                    Positioned(
                      top: 1,
                      left: (marker - 10).clamp(0.0, width - 20).toDouble(),
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.gold, width: 4),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                belowFair ? Icons.info_rounded : Icons.check_circle_rounded,
                size: 18,
                color: verdictColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  verdict,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: verdictColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Milestone escrow: 30% / 40% / 30%
  // ---------------------------------------------------------------------
  Widget _buildMilestones() {
    final int total = job.budgetAverage;
    final items = [
      ('30%', 'Booking', (total * 0.3).round()),
      ('40%', 'Mid-project', (total * 0.4).round()),
      ('30%', 'Completion', (total * 0.3).round()),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _title('Protected payment'),
            const Spacer(),
            const Icon(Icons.lock_rounded, size: 16, color: AppColors.primary),
            const SizedBox(width: 4),
            const Text(
              'Escrow',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: List.generate(items.length, (i) {
            final item = items[i];
            return Expanded(
              child: Container(
                margin: EdgeInsets.only(right: i < items.length - 1 ? 10 : 0),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.mintSoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Text(
                      item.$1,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.$2,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rs. ${Job.format(item.$3)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 10),
        const Text(
          'Money is released only when both client and student confirm '
          'the milestone.',
          style: TextStyle(fontSize: 12.5, color: AppColors.textGrey, height: 1.4),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // AI Scam Check
  // ---------------------------------------------------------------------
  Widget _buildScamCheck() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F8F0),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.gpp_good_rounded, color: AppColors.success, size: 30),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI Scam Check: Passed',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.success,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'No advance-fee request, clear deliverables and a '
                  'realistic budget.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: AppColors.textGrey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Bottom bar: Chat + Apply
  // ---------------------------------------------------------------------
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primary, width: 1.5),
              ),
              child: const Icon(Icons.chat_bubble_outline_rounded,
                  color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _isLocked
                  ? PrimaryButton(
                      text: 'Locked - Verified Pro only',
                      icon: Icons.lock_rounded,
                      type: AppButtonType.outlined,
                      onPressed: () =>
                          Navigator.pushNamed(context, AppRoutes.trustTier),
                    )
                  : PrimaryButton(
                      text: job.type == JobType.startup
                          ? 'Join Team'
                          : 'Apply Now',
                      icon: Icons.send_rounded,
                      onPressed: _openApplySheet,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Apply bottom sheet: bid amount + cover note
// ---------------------------------------------------------------------------

class _ApplySheet extends StatefulWidget {
  final Job job;

  const _ApplySheet({required this.job});

  @override
  State<_ApplySheet> createState() => _ApplySheetState();
}

class _ApplySheetState extends State<_ApplySheet> {
  late final TextEditingController _bidController;
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _bidController =
        TextEditingController(text: widget.job.budgetAverage.toString());
  }

  @override
  void dispose() {
    _bidController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('Proposal sent successfully!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool showBid = widget.job.type == JobType.gig;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Send your proposal',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                widget.job.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textGrey, fontSize: 13.5),
              ),
              const SizedBox(height: 20),
              if (showBid) ...[
                AppTextField(
                  label: 'Your price (Rs.)',
                  hint: 'e.g. 10000',
                  icon: Icons.payments_rounded,
                  controller: _bidController,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
              ],
              const Text(
                'Cover note',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _noteController,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Tell the client why you are a great fit...',
                ),
              ),
              const SizedBox(height: 22),
              PrimaryButton(
                text: 'Submit Proposal',
                icon: Icons.send_rounded,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
