import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_routes.dart';
import '../data/mock_data.dart';
import '../widgets/primary_button.dart';
import '../widgets/trust_badge.dart';
import '../widgets/user_avatar.dart';

/// SCREEN 7: Student Profile
/// University, trust badge, stats, AI-extracted skills, portfolio, reviews.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeader(context),

            // Stats card header ke upar overlap karta hai
            Transform.translate(
              offset: const Offset(0, -34),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _buildStatsCard(),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
              child: Transform.translate(
                offset: const Offset(0, -12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ---- About ----
                    _title('About'),
                    const SizedBox(height: 10),
                    const Text(
                      'Software Engineering student who loves building clean '
                      'mobile apps. I take on small projects to grow my '
                      'portfolio and always deliver on time.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: AppColors.textGrey,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildEducationCard(),
                    const SizedBox(height: 24),

                    // ---- Skills ----
                    Row(
                      children: [
                        _title('Skills'),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.mintSoft,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.auto_awesome_rounded,
                                  size: 13, color: AppColors.primary),
                              SizedBox(width: 4),
                              Text(
                                'AI extracted',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: MockData.userSkills
                          .map((skill) => Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Text(
                                  skill,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 26),

                    // ---- Portfolio ----
                    _title('Portfolio'),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.35,
                      children: const [
                        _PortfolioTile(
                          title: 'Gym Tracker App',
                          icon: Icons.fitness_center_rounded,
                          color: Color(0xFF2F7DF6),
                        ),
                        _PortfolioTile(
                          title: 'Cafe Brand Kit',
                          icon: Icons.coffee_rounded,
                          color: Color(0xFFE8618C),
                        ),
                        _PortfolioTile(
                          title: 'Student Portal UI',
                          icon: Icons.dashboard_customize_rounded,
                          color: Color(0xFF7C5CFA),
                        ),
                        _PortfolioTile(
                          title: 'Food Delivery App',
                          icon: Icons.delivery_dining_rounded,
                          color: Color(0xFFF08A24),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),

                    // ---- Reviews ----
                    Row(
                      children: [
                        _title('Reviews'),
                        const Spacer(),
                        const Icon(Icons.star_rounded,
                            color: AppColors.gold, size: 20),
                        const SizedBox(width: 4),
                        Text(
                          '${MockData.rating}',
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const _ReviewCard(
                      name: 'Brew & Co.',
                      comment:
                          'Delivered the logo before the deadline and made '
                          'every change we asked for. Highly recommended!',
                      rating: 5,
                    ),
                    const _ReviewCard(
                      name: 'FitZone Lahore',
                      comment:
                          'Clean code and great communication. Would hire '
                          'again.',
                      rating: 5,
                    ),
                    const SizedBox(height: 14),
                    PrimaryButton(
                      text: 'Edit Profile',
                      icon: Icons.edit_rounded,
                      type: AppButtonType.outlined,
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _title(String text) {
    return Text(
      text,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
    );
  }

  // ---------------------------------------------------------------------
  // Header: avatar, name, university, badge
  // ---------------------------------------------------------------------
  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          12, MediaQuery.of(context).padding.top + 8, 12, 62),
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
                  'My Profile',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.settings_outlined, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const UserAvatar(
            initials: MockData.userInitials,
            tier: MockData.userTier,
            size: 104,
          ),
          const SizedBox(height: 14),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                MockData.userName,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(width: 6),
              Icon(Icons.verified_rounded, color: AppColors.blue, size: 22),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            MockData.university,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 14),
          // Badge par tap -> Trust Journey screen
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, AppRoutes.trustTier),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TrustBadge(tier: MockData.userTier),
                SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded, color: Colors.white70),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Stats: gigs, rating, repeat clients
  // ---------------------------------------------------------------------
  Widget _buildStatsCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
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
          _stat('${MockData.gigsCompleted}', 'Gigs done'),
          Container(width: 1, height: 40, color: AppColors.border),
          _stat('${MockData.rating}', 'Rating'),
          Container(width: 1, height: 40, color: AppColors.border),
          _stat('${MockData.monthsActive} mo', 'Active'),
        ],
      ),
    );
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Education card
  // ---------------------------------------------------------------------
  Widget _buildEducationCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.mintSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.school_rounded, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  MockData.degree,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 2),
                Text(
                  'Graduating ${MockData.graduationYear}',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textGrey),
                ),
              ],
            ),
          ),
          const Icon(Icons.verified_rounded, color: AppColors.blue, size: 20),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Portfolio tile
// ---------------------------------------------------------------------------

class _PortfolioTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;

  const _PortfolioTile({
    required this.title,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.withValues(alpha: 0.65)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const Spacer(),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Review card
// ---------------------------------------------------------------------------

class _ReviewCard extends StatelessWidget {
  final String name;
  final String comment;
  final int rating;

  const _ReviewCard({
    required this.name,
    required this.comment,
    required this.rating,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                name,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
              const Spacer(),
              ...List.generate(
                rating,
                (_) => const Icon(Icons.star_rounded,
                    color: AppColors.gold, size: 17),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            comment,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: AppColors.textGrey,
            ),
          ),
        ],
      ),
    );
  }
}
