import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../data/mock_data.dart';
import '../models/trust_tier.dart';

/// SCREEN 8: Trust Journey (Trust-Tier Status)
/// Talaash ka sab se unique feature:
/// New User -> Active Member (Blue Tick) -> Verified Pro (Gold Tag)
/// Ye rule-based hai (AI nahi), har promotion ka audit log bhi hai.
class TrustTierScreen extends StatelessWidget {
  const TrustTierScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHero(context),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your journey',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 16),
                  _buildTimeline(),
                  const SizedBox(height: 10),
                  _buildRuleExplainer(),
                  const SizedBox(height: 24),
                  const Text(
                    'Trust log',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Every badge you earn is recorded here.',
                    style: TextStyle(fontSize: 13, color: AppColors.textGrey),
                  ),
                  const SizedBox(height: 14),
                  const _LogItem(
                    title: 'Active Member awarded',
                    detail: '3 months of continuous activity',
                    date: '14 Jun 2026',
                    tier: TrustTier.activeMember,
                  ),
                  const _LogItem(
                    title: 'Account created',
                    detail: 'University email verified',
                    date: '14 Mar 2026',
                    tier: TrustTier.newUser,
                    isLast: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Hero: circular progress + message
  // ---------------------------------------------------------------------
  Widget _buildHero(BuildContext context) {
    final double progress = MockData.monthsActive / 12;
    final int monthsLeft = 12 - MockData.monthsActive;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          12, MediaQuery.of(context).padding.top + 8, 12, 34),
      decoration: const BoxDecoration(
        gradient: AppColors.mainGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 20),
              ),
              const Expanded(
                child: Text(
                  'Trust Journey',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 48), // balance ke liye
            ],
          ),
          const SizedBox(height: 14),

          // ---- Circular progress ----
          SizedBox(
            width: 168,
            height: 168,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 168,
                  height: 168,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 11,
                    strokeCap: StrokeCap.round,
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    valueColor: const AlwaysStoppedAnimation(AppColors.gold),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(MockData.userTier.icon,
                        color: MockData.userTier.color, size: 34),
                    const SizedBox(height: 4),
                    Text(
                      '${MockData.monthsActive}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'of 12 months',
                      style: TextStyle(color: Colors.white70, fontSize: 12.5),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            "You're an ${MockData.userTier.label}",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              '$monthsLeft more months and 1 repeat client to unlock the '
              'Gold Tag',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Timeline: 3 tiers
  // ---------------------------------------------------------------------
  Widget _buildTimeline() {
    return Column(
      children: [
        _TierStep(
          tier: TrustTier.newUser,
          status: _StepStatus.done,
          criteria: const [
            _Criterion('University email verified', true),
          ],
          benefit: 'Basic marketplace access',
        ),
        _TierStep(
          tier: TrustTier.activeMember,
          status: _StepStatus.done,
          criteria: const [
            _Criterion('3 months of continuous activity', true),
          ],
          benefit: 'Blue Tick on profile and a small search-ranking boost',
        ),
        _TierStep(
          tier: TrustTier.verifiedPro,
          status: _StepStatus.current,
          isLast: true,
          criteria: const [
            _Criterion('12 months of activity', false,
                progress: MockData.monthsActive / 12,
                progressText: '${MockData.monthsActive} / 12 months'),
            _Criterion('At least one repeat client', false,
                progressText: '${MockData.repeatClients} / 1 client'),
          ],
          benefit: 'Gold Tag, top search placement and access to '
              '"Verified Pro only" posts',
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // "Rule based, not AI" explainer
  // ---------------------------------------------------------------------
  Widget _buildRuleExplainer() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.mintSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.rule_rounded, color: AppColors.primary, size: 28),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Earned, not guessed',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Badges follow fixed, transparent rules. AI can suggest '
                  'and explain, but only the rule engine awards a badge.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Timeline step
// ---------------------------------------------------------------------------

enum _StepStatus { done, current, locked }

class _Criterion {
  final String text;
  final bool done;
  final double? progress; // 0.0 - 1.0 (optional progress bar)
  final String? progressText;

  const _Criterion(this.text, this.done, {this.progress, this.progressText});
}

class _TierStep extends StatelessWidget {
  final TrustTier tier;
  final _StepStatus status;
  final List<_Criterion> criteria;
  final String benefit;
  final bool isLast;

  const _TierStep({
    required this.tier,
    required this.status,
    required this.criteria,
    required this.benefit,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool done = status == _StepStatus.done;
    final bool current = status == _StepStatus.current;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ---- Left: circle + vertical line ----
          SizedBox(
            width: 46,
            child: Column(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: done || current ? tier.softColor : AppColors.border,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: done || current ? tier.color : AppColors.border,
                      width: 2.5,
                    ),
                  ),
                  child: Icon(
                    done ? Icons.check_rounded : tier.icon,
                    color: done || current ? tier.color : AppColors.textGrey,
                    size: 22,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 3,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: done ? AppColors.accent : AppColors.border,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // ---- Right: card ----
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: current
                        ? tier.color.withValues(alpha: 0.6)
                        : AppColors.border,
                    width: current ? 1.8 : 1,
                  ),
                  boxShadow: current
                      ? [
                          BoxShadow(
                            color: tier.color.withValues(alpha: 0.18),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tier.label,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        _statusChip(),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...criteria.map(_buildCriterion),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.card_giftcard_rounded,
                            size: 16, color: tier.textColor),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            benefit,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              color: tier.textColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip() {
    String text;
    Color bg;
    Color fg;
    switch (status) {
      case _StepStatus.done:
        text = 'Completed';
        bg = const Color(0xFFE8F8F0);
        fg = AppColors.success;
        break;
      case _StepStatus.current:
        text = 'In progress';
        bg = AppColors.goldSoft;
        fg = AppColors.goldDark;
        break;
      case _StepStatus.locked:
        text = 'Locked';
        bg = AppColors.border;
        fg = AppColors.textGrey;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }

  Widget _buildCriterion(_Criterion c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                c.done
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 19,
                color: c.done ? AppColors.success : AppColors.textGrey,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  c.text,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (c.progressText != null)
                Text(
                  c.progressText!,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textGrey,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          if (c.progress != null) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 27),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: c.progress,
                  minHeight: 7,
                  backgroundColor: AppColors.border,
                  valueColor: const AlwaysStoppedAnimation(AppColors.gold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Trust log item (TrustTierLog table ka design)
// ---------------------------------------------------------------------------

class _LogItem extends StatelessWidget {
  final String title;
  final String detail;
  final String date;
  final TrustTier tier;
  final bool isLast;

  const _LogItem({
    required this.title,
    required this.detail,
    required this.date,
    required this.tier,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tier.softColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(tier.icon, color: tier.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textGrey,
                  ),
                ),
              ],
            ),
          ),
          Text(
            date,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textGrey,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
