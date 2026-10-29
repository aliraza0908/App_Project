import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_routes.dart';
import '../data/mock_data.dart';
import '../models/job.dart';
import '../widgets/job_card.dart';
import '../widgets/section_header.dart';
import '../widgets/trust_badge.dart';
import '../widgets/user_avatar.dart';
import 'job_detail_screen.dart';

/// SCREEN 5: Home Dashboard
/// - Greeting + trust ring avatar
/// - Trust progress banner
/// - Gigs / Fresher Jobs / Startups switch
/// - AI Picks (smart matching) + latest list
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  JobType _selectedType = JobType.gig;
  String _selectedCategory = 'All';

  /// Selected type aur category ke hisaab se filtered list
  List<Job> get _filteredJobs {
    return MockData.jobs.where((job) {
      final bool typeMatch = job.type == _selectedType;
      final bool categoryMatch =
          _selectedCategory == 'All' || job.category == _selectedCategory;
      return typeMatch && categoryMatch;
    }).toList();
  }

  /// AI Picks: sab se zyada match wale top 4
  List<Job> get _aiPicks {
    final list = List<Job>.from(MockData.jobs);
    list.sort((a, b) => b.matchPercent.compareTo(a.matchPercent));
    return list.take(4).toList();
  }

  void _openJob(Job job) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => JobDetailScreen(job: job)),
    );
  }

  void _onNavTap(int index) {
    if (index == 4) {
      Navigator.pushNamed(context, AppRoutes.profile);
    } else if (index != 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This screen is coming soon')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final jobs = _filteredJobs;

    return Scaffold(
      bottomNavigationBar: _BottomBar(onTap: _onNavTap),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          children: [
            _buildHeader(),
            const SizedBox(height: 20),
            _buildSearchBar(),
            const SizedBox(height: 20),
            _buildTrustBanner(),
            const SizedBox(height: 24),

            // ---- AI Picks ----
            const SectionHeader(
              title: 'AI Picks for You',
              icon: Icons.auto_awesome_rounded,
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 168,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _aiPicks.length,
                itemBuilder: (context, index) => _AiPickCard(
                  job: _aiPicks[index],
                  onTap: () => _openJob(_aiPicks[index]),
                ),
              ),
            ),
            const SizedBox(height: 26),

            // ---- Type switch ----
            _TypeSelector(
              selected: _selectedType,
              onChanged: (type) => setState(() => _selectedType = type),
            ),
            const SizedBox(height: 16),

            // ---- Categories ----
            SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: MockData.categories.length,
                itemBuilder: (context, index) {
                  final category = MockData.categories[index];
                  final bool selected = category == _selectedCategory;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategory = category),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color:
                              selected ? AppColors.primary : AppColors.border,
                        ),
                      ),
                      child: Text(
                        category,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : AppColors.textGrey,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 22),

            // ---- List ----
            SectionHeader(
              title: 'Latest ${_selectedType.label}s',
              actionText: '${jobs.length} found',
            ),
            const SizedBox(height: 14),
            if (jobs.isEmpty)
              const _EmptyState()
            else
              ...jobs.map((job) => JobCard(job: job, onTap: () => _openJob(job))),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Header: avatar + greeting + notification bell
  // ---------------------------------------------------------------------
  Widget _buildHeader() {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.pushNamed(context, AppRoutes.profile),
          child: const UserAvatar(
            initials: MockData.userInitials,
            tier: MockData.userTier,
            size: 54,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Assalam o Alaikum 👋',
                style: TextStyle(fontSize: 13, color: AppColors.textGrey),
              ),
              SizedBox(height: 2),
              Text(
                MockData.userName,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
        // Notification bell with red dot
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: AppColors.border),
              ),
              child: const Icon(Icons.notifications_none_rounded,
                  color: AppColors.textDark),
            ),
            Positioned(
              right: 12,
              top: 11,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // Search bar + filter button
  // ---------------------------------------------------------------------
  Widget _buildSearchBar() {
    return Row(
      children: [
        const Expanded(
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search gigs, skills, jobs...',
              prefixIcon: Icon(Icons.search_rounded, color: AppColors.textGrey),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            gradient: AppColors.accentGradient,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.tune_rounded, color: Colors.white),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // Trust banner: current tier + progress to Verified Pro
  // ---------------------------------------------------------------------
  Widget _buildTrustBanner() {
    final double progress = MockData.monthsActive / 12;
    final int monthsLeft = 12 - MockData.monthsActive;

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, AppRoutes.trustTier),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: AppColors.mainGradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.3),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Your trust level',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                const TrustBadge(tier: MockData.userTier, small: true),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '$monthsLeft months to Verified Pro',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 9,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation(AppColors.gold),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  '${MockData.monthsActive} of 12 months active',
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const Spacer(),
                const Text(
                  'View journey',
                  style: TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.gold, size: 18),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Gigs / Fresher Jobs / Startups switch
// ---------------------------------------------------------------------------

class _TypeSelector extends StatelessWidget {
  final JobType selected;
  final ValueChanged<JobType> onChanged;

  const _TypeSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _item(JobType.gig, 'Gigs', Icons.bolt_rounded),
          _item(JobType.job, 'Jobs', Icons.work_rounded),
          _item(JobType.startup, 'Startups', Icons.rocket_launch_rounded),
        ],
      ),
    );
  }

  Widget _item(JobType type, String text, IconData icon) {
    final bool isSelected = selected == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            gradient: isSelected ? AppColors.accentGradient : null,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 18,
                  color: isSelected ? Colors.white : AppColors.textGrey),
              const SizedBox(width: 6),
              Text(
                text,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : AppColors.textGrey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// AI Pick card (colored, horizontal scroll)
// ---------------------------------------------------------------------------

class _AiPickCard extends StatelessWidget {
  final Job job;
  final VoidCallback onTap;

  const _AiPickCard({required this.job, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 250,
        margin: const EdgeInsets.only(right: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [job.color, job.color.withValues(alpha: 0.7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: job.color.withValues(alpha: 0.3),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.auto_awesome_rounded,
                          size: 13, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        '${job.matchPercent}% match',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Icon(job.icon, color: Colors.white.withValues(alpha: 0.9)),
              ],
            ),
            const Spacer(),
            Text(
              job.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              job.budgetText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Jab list khali ho
// ---------------------------------------------------------------------------

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40),
      alignment: Alignment.center,
      child: const Column(
        children: [
          Icon(Icons.search_off_rounded, size: 52, color: AppColors.border),
          SizedBox(height: 12),
          Text(
            'Nothing here yet',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 4),
          Text(
            'Try another category',
            style: TextStyle(color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom navigation bar (beech mein "+" Post button)
// ---------------------------------------------------------------------------

class _BottomBar extends StatelessWidget {
  final ValueChanged<int> onTap;

  const _BottomBar({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 70,
          child: Row(
            children: [
              _navItem(0, Icons.home_rounded, 'Home', true),
              _navItem(1, Icons.explore_rounded, 'Explore', false),
              // Beech ka "Post" button
              Expanded(
                child: GestureDetector(
                  onTap: () => onTap(2),
                  child: Center(
                    child: Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        gradient: AppColors.accentGradient,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.add_rounded,
                          color: Colors.white, size: 30),
                    ),
                  ),
                ),
              ),
              _navItem(3, Icons.chat_bubble_rounded, 'Chat', false),
              _navItem(4, Icons.person_rounded, 'Profile', false),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label, bool active) {
    final Color color = active ? AppColors.primary : AppColors.textGrey;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
