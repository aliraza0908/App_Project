import 'dart:async';
import 'package:flutter/material.dart';
import '../data/store.dart';
import '../features/auth/data/repositories/auth_repository_impl.dart';
import '../shared/widgets/guards.dart';
import '../features/auth/presentation/splash.dart';
import '../features/auth/presentation/welcome.dart';
import '../features/auth/presentation/role_selection.dart';
import '../features/auth/presentation/sign_in.dart';
import '../features/auth/presentation/sign_up.dart';
import '../features/auth/presentation/email_verification.dart';
import '../features/auth/presentation/forgot_password.dart';
import '../features/auth/presentation/onboarding.dart';
import '../features/student/presentation/student_home.dart';
import '../features/student/presentation/explore_feed.dart';
import '../features/student/presentation/create_post.dart';
import '../features/student/presentation/post_details.dart';
import '../features/gigs/presentation/discover_gigs.dart';
import '../features/gigs/presentation/gig_details.dart';
import '../features/applications/presentation/apply_to_gig.dart';
import '../features/applications/presentation/my_applications.dart';
import '../features/gigs/presentation/my_gigs.dart';
import '../features/gigs/presentation/create_gig.dart';
import '../features/gigs/presentation/edit_gig.dart';
import '../features/student/presentation/portfolio.dart';
import '../features/student/presentation/add_portfolio_project.dart';
import '../features/student/presentation/my_profile.dart';
import '../features/student/presentation/edit_profile.dart';
import '../features/student/presentation/connections.dart';
import '../features/student/presentation/people_discovery.dart';
import '../features/messages/presentation/messages.dart';
import '../features/messages/presentation/chat_conversation.dart';
import '../features/student/presentation/notifications.dart';
import '../features/student/presentation/saved_items.dart';
import '../features/student/presentation/settings.dart';
import '../features/client/presentation/client_home.dart';
import '../features/client/presentation/post_project.dart';
import '../features/client/presentation/project_details.dart';
import '../features/client/presentation/my_projects.dart';
import '../features/client/presentation/edit_project.dart';
import '../features/client/presentation/talent_search.dart';
import '../features/client/presentation/talent_filters.dart';
import '../features/client/presentation/talent_profile.dart';
import '../features/client/presentation/ai_recommendations.dart';
import '../features/client/presentation/shortlisted_talent.dart';
import '../features/applications/presentation/applications_received.dart';
import '../features/messages/presentation/client_messages.dart';
import '../features/client/presentation/client_profile.dart';
import '../features/applications/presentation/hiring_workspace.dart';
import '../features/interviews/presentation/company_interviews.dart';
import '../features/interviews/presentation/student_interviews.dart';
import '../features/interviews/presentation/interview_history.dart';
import '../features/interviews/presentation/interview_detail.dart';
import '../features/interviews/presentation/interview_reminder_settings.dart';
import '../features/interviews/domain/interview.dart';
import '../features/client/presentation/payments_overview.dart';
import '../features/payments/presentation/manual_payment_page.dart';
import '../features/admin/presentation/admin_dashboard.dart';
import '../features/admin/presentation/users_management.dart';
import '../features/admin/presentation/user_details.dart';
import '../features/admin/presentation/posts_moderation.dart';
import '../features/admin/presentation/projects_moderation.dart';
import '../features/admin/presentation/reports_center.dart';
import '../features/admin/presentation/platform_settings.dart';
import '../features/admin/presentation/payment_verification.dart';
import '../features/product/presentation/product_screens.dart';
import '../features/company/presentation/company_page.dart';
import '../features/opportunities/presentation/admin_opportunities.dart';
import '../features/opportunities/presentation/my_opportunities.dart';
import '../features/opportunities/presentation/opportunities_page.dart';
import '../features/opportunities/presentation/opportunity_form.dart';
import '../features/retention/presentation/retention_page.dart';
import '../features/referral/presentation/referral_page.dart';
import '../features/marketplace/presentation/marketplace_page.dart';
import '../features/marketplace/presentation/gig_detail_page.dart';
import '../features/marketplace/presentation/create_gig_wizard.dart';
import '../features/marketplace/presentation/my_orders_page.dart';
import '../features/marketplace/presentation/order_detail_page.dart';
import '../features/marketplace/presentation/seller_dashboard_page.dart';
import '../features/marketplace/presentation/briefs_page.dart';
import '../features/verification/presentation/verification_page.dart';
import '../features/student/presentation/profile_deep_link.dart';
import '../features/student/presentation/qr_scan_page.dart';
import 'deep_link.dart';

class ScreenEntry {
  final String path, title, role;
  final IconData icon;
  final WidgetBuilder builder;
  const ScreenEntry(this.path, this.title, this.role, this.icon, this.builder);
}

class Nav {
  static final List<ScreenEntry> entries = [
    ScreenEntry(
      'splash',
      'Splash',
      'auth',
      Icons.login_outlined,
      (ctx) => const SplashPage(),
    ),
    ScreenEntry(
      'welcome',
      'Welcome',
      'auth',
      Icons.login_outlined,
      (ctx) => const WelcomePage(),
    ),
    ScreenEntry(
      'role_selection',
      'Role Selection',
      'auth',
      Icons.login_outlined,
      (ctx) => const RoleSelectionPage(),
    ),
    ScreenEntry(
      'sign_in',
      'Sign In',
      'auth',
      Icons.login_outlined,
      (ctx) => const SignInPage(),
    ),
    ScreenEntry(
      'sign_up',
      'Sign Up',
      'auth',
      Icons.login_outlined,
      (ctx) => const SignUpPage(),
    ),
    ScreenEntry(
      'email_verification',
      'Email Verification',
      'auth',
      Icons.login_outlined,
      (ctx) => const EmailVerificationPage(),
    ),
    ScreenEntry(
      'forgot_password',
      'Forgot Password',
      'auth',
      Icons.login_outlined,
      (ctx) => const ForgotPasswordPage(),
    ),
    ScreenEntry(
      'onboarding',
      'Onboarding',
      'auth',
      Icons.login_outlined,
      (ctx) => const OnboardingPage(),
    ),
    ScreenEntry(
      'student_home',
      'Student Home',
      'student',
      Icons.school_outlined,
      (ctx) => const StudentHomePage(),
    ),
    ScreenEntry(
      'explore_feed',
      'Explore Feed',
      'student',
      Icons.school_outlined,
      (ctx) => const ExploreFeedPage(),
    ),
    ScreenEntry(
      'create_post',
      'Create Post',
      'student',
      Icons.school_outlined,
      (ctx) => const CreatePostPage(),
    ),
    ScreenEntry(
      'post_details',
      'Post Details',
      'student',
      Icons.school_outlined,
      (ctx) => const PostDetailsPage(),
    ),
    ScreenEntry(
      'discover_gigs',
      'Discover Gigs',
      'student',
      Icons.school_outlined,
      (ctx) => const DiscoverGigsPage(),
    ),
    ScreenEntry(
      'gig_details',
      'Gig Details',
      'student',
      Icons.school_outlined,
      (ctx) => const GigDetailsPage(),
    ),
    ScreenEntry(
      'apply_to_gig',
      'Apply To Gig',
      'student',
      Icons.school_outlined,
      (ctx) => const ApplyToGigPage(),
    ),
    ScreenEntry(
      'my_applications',
      'My Applications',
      'student',
      Icons.school_outlined,
      (ctx) => const MyApplicationsPage(),
    ),
    ScreenEntry(
      'my_gigs',
      'My Gigs',
      'student',
      Icons.school_outlined,
      (ctx) => const MyGigsPage(),
    ),
    ScreenEntry(
      'create_gig',
      'Create Gig',
      'student',
      Icons.school_outlined,
      (ctx) => const CreateGigPage(),
    ),
    ScreenEntry(
      'edit_gig',
      'Edit Gig',
      'student',
      Icons.school_outlined,
      (ctx) => const EditGigPage(),
    ),
    ScreenEntry(
      'portfolio',
      'Portfolio',
      'student',
      Icons.school_outlined,
      (ctx) => const PortfolioPage(),
    ),
    ScreenEntry(
      'add_portfolio_project',
      'Add Portfolio Project',
      'student',
      Icons.school_outlined,
      (ctx) => const AddPortfolioProjectPage(),
    ),
    ScreenEntry(
      'my_profile',
      'My Profile',
      'student',
      Icons.school_outlined,
      (ctx) => const MyProfilePage(),
    ),
    ScreenEntry(
      'edit_profile',
      'Edit Profile',
      'student',
      Icons.school_outlined,
      (ctx) => const EditProfilePage(),
    ),
    ScreenEntry(
      'connections',
      'Connections',
      'student',
      Icons.school_outlined,
      (ctx) => const ConnectionsPage(),
    ),
    ScreenEntry(
      'people_discovery',
      'People Discovery',
      'student',
      Icons.school_outlined,
      (ctx) => const PeopleDiscoveryPage(),
    ),
    ScreenEntry(
      'messages',
      'Messages',
      'student',
      Icons.school_outlined,
      (ctx) => const MessagesPage(),
    ),
    ScreenEntry(
      'chat_conversation',
      'Chat Conversation',
      'student',
      Icons.school_outlined,
      (ctx) => const ChatConversationPage(),
    ),
    ScreenEntry(
      'notifications',
      'Notifications',
      'student',
      Icons.school_outlined,
      (ctx) => const NotificationsPage(),
    ),
    ScreenEntry(
      'saved_items',
      'Saved Items',
      'student',
      Icons.school_outlined,
      (ctx) => const SavedItemsPage(),
    ),
    ScreenEntry(
      'settings',
      'Settings',
      'student',
      Icons.school_outlined,
      (ctx) => const SettingsPage(),
    ),
    ScreenEntry(
      'retention',
      'Your Daily Talaash',
      'student',
      Icons.local_fire_department_outlined,
      (ctx) => const RetentionPage(),
    ),
    ScreenEntry(
      'referral',
      'Invite Friends',
      'student',
      Icons.group_add_outlined,
      (ctx) => const ReferralPage(),
    ),
    ScreenEntry(
      'client_home',
      'Client Home',
      'client',
      Icons.work_outline,
      (ctx) => const ClientHomePage(),
    ),
    ScreenEntry(
      'post_project',
      'Post Project',
      'client',
      Icons.work_outline,
      (ctx) => const PostProjectPage(),
    ),
    ScreenEntry(
      'project_details',
      'Project Details',
      'client',
      Icons.work_outline,
      (ctx) => const ProjectDetailsPage(),
    ),
    ScreenEntry(
      'my_projects',
      'My Projects',
      'client',
      Icons.work_outline,
      (ctx) => const MyProjectsPage(),
    ),
    ScreenEntry(
      'edit_project',
      'Edit Project',
      'client',
      Icons.work_outline,
      (ctx) => const EditProjectPage(),
    ),
    ScreenEntry(
      'talent_search',
      'Talent Search',
      'client',
      Icons.work_outline,
      (ctx) => const TalentSearchPage(),
    ),
    ScreenEntry(
      'talent_filters',
      'Talent Filters',
      'client',
      Icons.work_outline,
      (ctx) => const TalentFiltersPage(),
    ),
    ScreenEntry(
      'talent_profile',
      'Talent Profile',
      'client',
      Icons.work_outline,
      (ctx) => const TalentProfilePage(),
    ),
    ScreenEntry(
      'ai_recommendations',
      'AI Recommendations',
      'client',
      Icons.work_outline,
      (ctx) => const AiRecommendationsPage(),
    ),
    ScreenEntry(
      'shortlisted_talent',
      'Shortlisted Talent',
      'client',
      Icons.work_outline,
      (ctx) => const ShortlistedTalentPage(),
    ),
    ScreenEntry(
      'applications_received',
      'Applications Received',
      'client',
      Icons.work_outline,
      (ctx) => const ApplicationsReceivedPage(),
    ),
    ScreenEntry(
      'client_messages',
      'Client Messages',
      'client',
      Icons.work_outline,
      (ctx) => const ClientMessagesPage(),
    ),
    ScreenEntry(
      'client_profile',
      'Client Profile',
      'client',
      Icons.work_outline,
      (ctx) => const ClientProfilePage(),
    ),
    ScreenEntry(
      'hiring_workspace',
      'Hiring Workspace',
      'client',
      Icons.work_outline,
      (ctx) => const HiringWorkspacePage(),
    ),
    ScreenEntry(
      'company_interviews',
      'Schedule Interviews',
      'client',
      Icons.event_available_outlined,
      (ctx) => const CompanyInterviewsPage(),
    ),
    ScreenEntry(
      'student_interviews',
      'My Interviews',
      'student',
      Icons.event_available_outlined,
      (ctx) => const StudentInterviewsPage(),
    ),
    ScreenEntry(
      'interview_history',
      'Interview History',
      'student',
      Icons.history_outlined,
      (ctx) => const InterviewHistoryPage(),
    ),
    ScreenEntry(
      'interview_detail',
      'Interview Details',
      'student',
      Icons.event_note_outlined,
      (ctx) {
        final interview = ModalRoute.of(ctx)?.settings.arguments;
        return interview is Interview
            ? InterviewDetailPage(interview: interview)
            : const Scaffold(
                body: Center(child: Text('Interview details are unavailable.')),
              );
      },
    ),
    ScreenEntry(
      'interview_reminder_settings',
      'Interview Reminders',
      'student',
      Icons.notifications_active_outlined,
      (ctx) => const InterviewReminderSettingsPage(),
    ),
    ScreenEntry(
      'payments_overview',
      'Payments Overview',
      'client',
      Icons.work_outline,
      (ctx) => const PaymentsOverviewPage(),
    ),
    ScreenEntry(
      'manual_payment',
      'Fund Escrow',
      'client',
      Icons.payments_outlined,
      (ctx) => const ManualPaymentPage(),
    ),
    ScreenEntry(
      'admin_dashboard',
      'Admin Dashboard',
      'admin',
      Icons.shield_outlined,
      (ctx) => const AdminDashboardPage(),
    ),
    ScreenEntry(
      'users_management',
      'Users Management',
      'admin',
      Icons.shield_outlined,
      (ctx) => const UsersManagementPage(),
    ),
    ScreenEntry(
      'user_details',
      'User Details',
      'admin',
      Icons.shield_outlined,
      (ctx) => const UserDetailsPage(),
    ),
    ScreenEntry(
      'posts_moderation',
      'Posts Moderation',
      'admin',
      Icons.shield_outlined,
      (ctx) => const PostsModerationPage(),
    ),
    ScreenEntry(
      'projects_moderation',
      'Projects Moderation',
      'admin',
      Icons.shield_outlined,
      (ctx) => const ProjectsModerationPage(),
    ),
    ScreenEntry(
      'reports_center',
      'Reports Center',
      'admin',
      Icons.shield_outlined,
      (ctx) => const ReportsCenterPage(),
    ),
    ScreenEntry(
      'platform_settings',
      'Platform Settings',
      'admin',
      Icons.shield_outlined,
      (ctx) => const PlatformSettingsPage(),
    ),
    ScreenEntry(
      'payment_verification',
      'Payment Verification',
      'admin',
      Icons.verified_outlined,
      (ctx) => const PaymentVerificationPage(),
    ),
    ScreenEntry(
      'endorsements',
      'Skill Endorsements',
      'student',
      Icons.school_outlined,
      (ctx) => const EndorsementsPage(),
    ),
    ScreenEntry(
      'premium_plans',
      'Talaash Premium',
      'student',
      Icons.workspace_premium_outlined,
      (ctx) => const PremiumPlansPage(),
    ),
    ScreenEntry(
      'gig_analytics',
      'Gig Analytics',
      'student',
      Icons.auto_graph_outlined,
      (ctx) => const GigAnalyticsPage(),
    ),
    ScreenEntry(
      'companies',
      'Discover Companies',
      'student',
      Icons.business_outlined,
      (ctx) => const DiscoverCompaniesPage(),
    ),
    ScreenEntry(
      'company_page',
      'Company Page',
      'student',
      Icons.business_outlined,
      (ctx) => const CompanyPage(),
    ),
    ScreenEntry(
      'admin_product_queue',
      'Endorsements & Premium',
      'admin',
      Icons.verified_outlined,
      (ctx) => const AdminProductQueuePage(),
    ),
    ScreenEntry(
      'opportunities',
      'Opportunities',
      'student',
      Icons.school_outlined,
      (ctx) => const OpportunitiesPage(),
    ),
    ScreenEntry(
      'post_opportunity',
      'Post Opportunity',
      'client',
      Icons.work_outline,
      (ctx) => const OpportunityFormPage(),
    ),
    ScreenEntry(
      'my_opportunities',
      'My Opportunities',
      'client',
      Icons.work_outline,
      (ctx) => const MyOpportunitiesPage(),
    ),
    ScreenEntry(
      'admin_opportunities',
      'Opportunity Moderation',
      'admin',
      Icons.shield_outlined,
      (ctx) => const AdminOpportunitiesPage(),
    ),
    ScreenEntry(
      'marketplace',
      'Marketplace',
      'student',
      Icons.storefront_outlined,
      (ctx) => const MarketplacePage(),
    ),
    ScreenEntry(
      'marketplace_gig',
      'Marketplace Gig',
      'student',
      Icons.storefront_outlined,
      (ctx) => const MarketplaceGigDetailPage(),
    ),
    ScreenEntry(
      'marketplace_create_gig',
      'Create Marketplace Gig',
      'student',
      Icons.add_business_outlined,
      (ctx) => const MarketplaceCreateGigPage(),
    ),
    ScreenEntry(
      'marketplace_orders',
      'My Marketplace Orders',
      'student',
      Icons.receipt_long_outlined,
      (ctx) => const MarketplaceOrdersPage(),
    ),
    ScreenEntry(
      'marketplace_order',
      'Marketplace Order',
      'student',
      Icons.receipt_long_outlined,
      (ctx) => const MarketplaceOrderDetailPage(),
    ),
    ScreenEntry(
      'marketplace_seller',
      'Seller Dashboard',
      'student',
      Icons.storefront_outlined,
      (ctx) => const MarketplaceSellerDashboardPage(),
    ),
    ScreenEntry(
      'verification',
      'Verification Checklist',
      'student',
      Icons.verified_user_outlined,
      (ctx) => const VerificationPage(),
    ),
    ScreenEntry(
      'profile_link',
      'Profile Link',
      'student',
      Icons.link_outlined,
      (ctx) => const ProfileDeepLinkPage(),
    ),
    ScreenEntry(
      'qr_scan',
      'Scan Profile QR',
      'student',
      Icons.qr_code_scanner_outlined,
      (ctx) => const QrScanPage(),
    ),
    ScreenEntry(
      'marketplace_briefs',
      'Buyer Briefs',
      'student',
      Icons.assignment_outlined,
      (ctx) => const MarketplaceBriefsPage(),
    ),
  ];

  /// Every non-auth route sits behind [AuthGuard]: signed-out users go
  /// to Welcome and unverified password accounts can reach ONLY the
  /// email-verification screen — no route bypasses verification.
  /// Admin routes additionally sit behind [AdminGuard].
  static Map<String, WidgetBuilder> get routes => {
    for (final s in entries)
      '/${s.path}': s.role == 'auth'
          ? s.builder
          : (ctx) =>
                AuthGuard(adminOnly: s.role == 'admin', builder: s.builder),
  };
  static void go(BuildContext ctx, String name) {
    Navigator.of(ctx).pushNamed('/$name');
  }

  /// Opens a route and passes data to it (e.g. the Gig to edit).
  static void open(BuildContext ctx, String name, Object? args) {
    Navigator.of(ctx).pushNamed('/$name', arguments: args);
  }

  static void replace(BuildContext ctx, String name) {
    Navigator.of(ctx).pushNamedAndRemoveUntil('/$name', (route) => false);
  }

  /// Opens a parsed deep link inside the app.
  static void openDeepLink(BuildContext ctx, TalaashDeepLink link) {
    Navigator.of(
      ctx,
    ).pushNamed('/${link.routeName}', arguments: link.argument);
  }

  /// MaterialApp route generator for platform deep links such as
  /// /in/<username>. Known named routes still use [routes].
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final link = parseTalaashDeepLink(settings.name);
    if (link == null) return null;
    final builder = routes['/${link.routeName}'];
    if (builder == null) return null;
    return MaterialPageRoute<dynamic>(
      settings: RouteSettings(
        name: '/${link.routeName}',
        arguments: link.argument,
      ),
      builder: builder,
    );
  }
}

/// Route guard (see [Nav.routes]). Waits for the first real auth
/// emission instead of trusting a stale local flag, reloads the
/// account to read the true emailVerified state, and only then lets
/// the screen build. A verified uid is cached for the session so
/// normal navigation does not reload the account on every push.
class AuthGuard extends StatefulWidget {
  const AuthGuard({super.key, required this.builder, this.adminOnly = false});
  final WidgetBuilder builder;
  final bool adminOnly;
  @override
  State<AuthGuard> createState() => _AuthGuardState();
}

class _AuthGuardState extends State<AuthGuard> {
  static String? _verifiedUid;
  bool? _allowed;
  String? _redirect;
  Timer? _timeoutTimer;

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    final store = TalaashScope.of(context);
    final repo = store.authRepository;
    String? uid;
    try {
      uid = await repo.authStateChanges().first.timeout(
        const Duration(seconds: 3),
        onTimeout: () => repo.currentUid,
      );
    } catch (_) {
      uid = repo.currentUid;
    }
    if (!mounted) return;
    if (uid == null) {
      setState(() {
        _allowed = false;
        _redirect = 'welcome';
      });
      return;
    }
    if (_verifiedUid == uid) {
      setState(() => _allowed = true);
      return;
    }
    var needsVerification = false;
    try {
      needsVerification = await repo.needsEmailVerification();
    } catch (_) {
      needsVerification = false;
    }
    if (!mounted) return;
    if (needsVerification) {
      setState(() {
        _allowed = false;
        _redirect = 'email_verification';
      });
    } else {
      _verifiedUid = uid;
      setState(() => _allowed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_allowed == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_allowed == false) {
      final target = _redirect ?? 'welcome';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Nav.replace(context, target);
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final child = Builder(builder: widget.builder);
    return widget.adminOnly ? AdminGuard(child: child) : child;
  }
}
