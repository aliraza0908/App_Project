import 'package:flutter/material.dart';
import '../screens/auth/splash.dart';
import '../screens/auth/welcome.dart';
import '../screens/auth/role_selection.dart';
import '../screens/auth/sign_in.dart';
import '../screens/auth/sign_up.dart';
import '../screens/auth/email_verification.dart';
import '../screens/auth/forgot_password.dart';
import '../screens/auth/onboarding.dart';
import '../screens/student/student_home.dart';
import '../screens/student/explore_feed.dart';
import '../screens/student/create_post.dart';
import '../screens/student/post_details.dart';
import '../screens/student/discover_gigs.dart';
import '../screens/student/gig_details.dart';
import '../screens/student/apply_to_gig.dart';
import '../screens/student/my_applications.dart';
import '../screens/student/my_gigs.dart';
import '../screens/student/create_gig.dart';
import '../screens/student/edit_gig.dart';
import '../screens/student/portfolio.dart';
import '../screens/student/add_portfolio_project.dart';
import '../screens/student/my_profile.dart';
import '../screens/student/edit_profile.dart';
import '../screens/student/connections.dart';
import '../screens/student/people_discovery.dart';
import '../screens/student/messages.dart';
import '../screens/student/chat_conversation.dart';
import '../screens/student/notifications.dart';
import '../screens/student/saved_items.dart';
import '../screens/student/settings.dart';
import '../screens/client/client_home.dart';
import '../screens/client/post_project.dart';
import '../screens/client/project_details.dart';
import '../screens/client/my_projects.dart';
import '../screens/client/edit_project.dart';
import '../screens/client/talent_search.dart';
import '../screens/client/talent_filters.dart';
import '../screens/client/talent_profile.dart';
import '../screens/client/ai_recommendations.dart';
import '../screens/client/shortlisted_talent.dart';
import '../screens/client/applications_received.dart';
import '../screens/client/client_messages.dart';
import '../screens/client/client_profile.dart';
import '../screens/client/hiring_workspace.dart';
import '../screens/client/payments_overview.dart';
import '../screens/admin/admin_dashboard.dart';
import '../screens/admin/users_management.dart';
import '../screens/admin/user_details.dart';
import '../screens/admin/posts_moderation.dart';
import '../screens/admin/projects_moderation.dart';
import '../screens/admin/reports_center.dart';
import '../screens/admin/platform_settings.dart';
class ScreenEntry {
 final String path,title,role;final IconData icon;final WidgetBuilder builder;
 const ScreenEntry(this.path,this.title,this.role,this.icon,this.builder);
}
class Nav {
 static final List<ScreenEntry> entries=[
  ScreenEntry('splash', 'Splash', 'auth', Icons.login_outlined, (ctx) => const SplashPage()),
  ScreenEntry('welcome', 'Welcome', 'auth', Icons.login_outlined, (ctx) => const WelcomePage()),
  ScreenEntry('role_selection', 'Role Selection', 'auth', Icons.login_outlined, (ctx) => const RoleSelectionPage()),
  ScreenEntry('sign_in', 'Sign In', 'auth', Icons.login_outlined, (ctx) => const SignInPage()),
  ScreenEntry('sign_up', 'Sign Up', 'auth', Icons.login_outlined, (ctx) => const SignUpPage()),
  ScreenEntry('email_verification', 'Email Verification', 'auth', Icons.login_outlined, (ctx) => const EmailVerificationPage()),
  ScreenEntry('forgot_password', 'Forgot Password', 'auth', Icons.login_outlined, (ctx) => const ForgotPasswordPage()),
  ScreenEntry('onboarding', 'Onboarding', 'auth', Icons.login_outlined, (ctx) => const OnboardingPage()),
  ScreenEntry('student_home', 'Student Home', 'student', Icons.school_outlined, (ctx) => const StudentHomePage()),
  ScreenEntry('explore_feed', 'Explore Feed', 'student', Icons.school_outlined, (ctx) => const ExploreFeedPage()),
  ScreenEntry('create_post', 'Create Post', 'student', Icons.school_outlined, (ctx) => const CreatePostPage()),
  ScreenEntry('post_details', 'Post Details', 'student', Icons.school_outlined, (ctx) => const PostDetailsPage()),
  ScreenEntry('discover_gigs', 'Discover Gigs', 'student', Icons.school_outlined, (ctx) => const DiscoverGigsPage()),
  ScreenEntry('gig_details', 'Gig Details', 'student', Icons.school_outlined, (ctx) => const GigDetailsPage()),
  ScreenEntry('apply_to_gig', 'Apply To Gig', 'student', Icons.school_outlined, (ctx) => const ApplyToGigPage()),
  ScreenEntry('my_applications', 'My Applications', 'student', Icons.school_outlined, (ctx) => const MyApplicationsPage()),
  ScreenEntry('my_gigs', 'My Gigs', 'student', Icons.school_outlined, (ctx) => const MyGigsPage()),
  ScreenEntry('create_gig', 'Create Gig', 'student', Icons.school_outlined, (ctx) => const CreateGigPage()),
  ScreenEntry('edit_gig', 'Edit Gig', 'student', Icons.school_outlined, (ctx) => const EditGigPage()),
  ScreenEntry('portfolio', 'Portfolio', 'student', Icons.school_outlined, (ctx) => const PortfolioPage()),
  ScreenEntry('add_portfolio_project', 'Add Portfolio Project', 'student', Icons.school_outlined, (ctx) => const AddPortfolioProjectPage()),
  ScreenEntry('my_profile', 'My Profile', 'student', Icons.school_outlined, (ctx) => const MyProfilePage()),
  ScreenEntry('edit_profile', 'Edit Profile', 'student', Icons.school_outlined, (ctx) => const EditProfilePage()),
  ScreenEntry('connections', 'Connections', 'student', Icons.school_outlined, (ctx) => const ConnectionsPage()),
  ScreenEntry('people_discovery', 'People Discovery', 'student', Icons.school_outlined, (ctx) => const PeopleDiscoveryPage()),
  ScreenEntry('messages', 'Messages', 'student', Icons.school_outlined, (ctx) => const MessagesPage()),
  ScreenEntry('chat_conversation', 'Chat Conversation', 'student', Icons.school_outlined, (ctx) => const ChatConversationPage()),
  ScreenEntry('notifications', 'Notifications', 'student', Icons.school_outlined, (ctx) => const NotificationsPage()),
  ScreenEntry('saved_items', 'Saved Items', 'student', Icons.school_outlined, (ctx) => const SavedItemsPage()),
  ScreenEntry('settings', 'Settings', 'student', Icons.school_outlined, (ctx) => const SettingsPage()),
  ScreenEntry('client_home', 'Client Home', 'client', Icons.work_outline, (ctx) => const ClientHomePage()),
  ScreenEntry('post_project', 'Post Project', 'client', Icons.work_outline, (ctx) => const PostProjectPage()),
  ScreenEntry('project_details', 'Project Details', 'client', Icons.work_outline, (ctx) => const ProjectDetailsPage()),
  ScreenEntry('my_projects', 'My Projects', 'client', Icons.work_outline, (ctx) => const MyProjectsPage()),
  ScreenEntry('edit_project', 'Edit Project', 'client', Icons.work_outline, (ctx) => const EditProjectPage()),
  ScreenEntry('talent_search', 'Talent Search', 'client', Icons.work_outline, (ctx) => const TalentSearchPage()),
  ScreenEntry('talent_filters', 'Talent Filters', 'client', Icons.work_outline, (ctx) => const TalentFiltersPage()),
  ScreenEntry('talent_profile', 'Talent Profile', 'client', Icons.work_outline, (ctx) => const TalentProfilePage()),
  ScreenEntry('ai_recommendations', 'AI Recommendations', 'client', Icons.work_outline, (ctx) => const AiRecommendationsPage()),
  ScreenEntry('shortlisted_talent', 'Shortlisted Talent', 'client', Icons.work_outline, (ctx) => const ShortlistedTalentPage()),
  ScreenEntry('applications_received', 'Applications Received', 'client', Icons.work_outline, (ctx) => const ApplicationsReceivedPage()),
  ScreenEntry('client_messages', 'Client Messages', 'client', Icons.work_outline, (ctx) => const ClientMessagesPage()),
  ScreenEntry('client_profile', 'Client Profile', 'client', Icons.work_outline, (ctx) => const ClientProfilePage()),
  ScreenEntry('hiring_workspace', 'Hiring Workspace', 'client', Icons.work_outline, (ctx) => const HiringWorkspacePage()),
  ScreenEntry('payments_overview', 'Payments Overview', 'client', Icons.work_outline, (ctx) => const PaymentsOverviewPage()),
  ScreenEntry('admin_dashboard', 'Admin Dashboard', 'admin', Icons.shield_outlined, (ctx) => const AdminDashboardPage()),
  ScreenEntry('users_management', 'Users Management', 'admin', Icons.shield_outlined, (ctx) => const UsersManagementPage()),
  ScreenEntry('user_details', 'User Details', 'admin', Icons.shield_outlined, (ctx) => const UserDetailsPage()),
  ScreenEntry('posts_moderation', 'Posts Moderation', 'admin', Icons.shield_outlined, (ctx) => const PostsModerationPage()),
  ScreenEntry('projects_moderation', 'Projects Moderation', 'admin', Icons.shield_outlined, (ctx) => const ProjectsModerationPage()),
  ScreenEntry('reports_center', 'Reports Center', 'admin', Icons.shield_outlined, (ctx) => const ReportsCenterPage()),
  ScreenEntry('platform_settings', 'Platform Settings', 'admin', Icons.shield_outlined, (ctx) => const PlatformSettingsPage()),
 ];
 static Map<String,WidgetBuilder> get routes => {for(final s in entries) '/${s.path}':s.builder};
 static void go(BuildContext ctx,String name) {Navigator.of(ctx).pushNamed('/$name');}
 /// Opens a route and passes data to it (e.g. the Gig to edit).
 static void open(BuildContext ctx,String name,Object? args) {Navigator.of(ctx).pushNamed('/$name',arguments:args);}
 static void replace(BuildContext ctx,String name) {Navigator.of(ctx).pushNamedAndRemoveUntil('/$name',(route)=>false);}
}
