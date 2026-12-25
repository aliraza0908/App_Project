import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/router.dart';
import '../../data/store.dart';
import 'media.dart';
import 'search.dart';

const space = SizedBox(height: 16);
Widget smallLabel(String value) => Padding(
  padding: const EdgeInsets.only(bottom: 10),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 20,
        height: 3.5,
        decoration: BoxDecoration(
          gradient: Pal.goldGradient,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        value.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Pal.tealDeep,
          letterSpacing: 2.2,
        ),
      ),
    ],
  ),
);
Widget tTitle(String value, {double size = 22}) => Text(
  value,
  style: TextStyle(
    fontSize: size,
    fontWeight: FontWeight.w900,
    letterSpacing: -.8,
  ),
);
Widget secondary(String value) => Builder(
  builder: (ctx) => Text(
    value,
    style: TextStyle(fontSize: 14, color: ctx.mutedColor, height: 1.5),
  ),
);
void toast(BuildContext ctx, String message) {
  ScaffoldMessenger.of(ctx).hideCurrentSnackBar();
  ScaffoldMessenger.of(ctx).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}

class TCard extends StatelessWidget {
  const TCard({
    super.key,
    required this.child,
    this.color = Pal.card,
    this.padding = 20,
  });
  final Widget child;
  final Color color;
  final double padding;
  @override
  Widget build(BuildContext ctx) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      gradient: color == Pal.card
          ? LinearGradient(
              colors: ctx.isDark
                  ? [Pal.darkCard, const Color(0xFF0A2748)]
                  : [Colors.white, const Color(0xFFF2F7FC)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            )
          : null,
      color: color == Pal.card
          ? null
          : (color == Pal.lilac ? ctx.lilacColor : color),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(
        color: ctx.isDark ? Pal.darkLine : const Color(0xFFCFE3F2),
      ),
      boxShadow: Pal.softShadow(ctx.isDark),
    ),
    child: Material(color: Colors.transparent, child: child),
  );
}

/// Talaash mark v3: deep navy rounded square, electric teal search
/// ring and a gold spark dot — "search" (talaash) + opportunity.
/// Used in the app bar, splash and launcher icon so the brand
/// matches everywhere.
class TalaashLogo extends StatelessWidget {
  const TalaashLogo({super.key, this.size = 36});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: Pal.brandGradient,
      borderRadius: BorderRadius.circular(size * .32),
      boxShadow: [
        BoxShadow(
          color: Pal.olive.withValues(alpha: .40),
          blurRadius: 14,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Icon(Icons.search_rounded, color: Pal.tealBright, size: size * .60),
        Positioned(
          right: size * .14,
          top: size * .12,
          child: Container(
            width: size * .22,
            height: size * .22,
            decoration: const BoxDecoration(
              gradient: Pal.goldGradient,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Sign-out that actually leaves: capture navigator + auth BEFORE any
/// pop/async gap. The old drawer code popped the drawer first, then
/// checked context.mounted on the unmounted drawer — navigation was
/// silently skipped and the user stayed on the same screen.
Future<void> confirmSignOut(BuildContext context) async {
  final navigator = Navigator.of(context);
  final auth = TalaashScope.auth(context);
  final store = TalaashScope.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Sign out?'),
      content: const Text('You will need to sign in again to use Talaash.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Stay'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Sign out'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  await auth.signOut();
  store.signedIn = false;
  store.refresh();
  navigator.pushNamedAndRemoveUntil('/welcome', (route) => false);
}

/// Primary action: teal gradient pill with navy ink text that lifts
/// and brightens on hover/press, scaling slightly while pressed.
class TButton extends StatefulWidget {
  const TButton(
    this.text, {
    super.key,
    required this.onTap,
    this.icon,
    this.outline = false,
    this.color = Pal.purple,
  });
  final String text;
  final VoidCallback onTap;
  final IconData? icon;
  final bool outline;
  final Color color;
  @override
  State<TButton> createState() => _TButtonState();
}

class _TButtonState extends State<TButton> {
  bool _active = false;

  @override
  Widget build(BuildContext ctx) {
    final isPrimary = widget.color == Pal.purple;
    final base = isPrimary ? Pal.olive : widget.color;
    final fg = widget.outline ? ctx.inkColor : Pal.plumDeep;
    return MouseRegion(
      onEnter: (_) => setState(() => _active = true),
      onExit: (_) => setState(() => _active = false),
      child: AnimatedScale(
        scale: _active ? .97 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, _active ? -2 : 0, 0),
          decoration: BoxDecoration(
            gradient: widget.outline
                ? null
                : (isPrimary
                      ? (_active
                            ? const LinearGradient(
                                colors: [Pal.olive, Pal.tealBright],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : Pal.oliveGradient)
                      : LinearGradient(
                          colors: [
                            Color.lerp(base, Colors.white, _active ? .18 : 0)!,
                            base.withValues(alpha: .82),
                          ],
                        )),
            color: widget.outline ? ctx.surfaceColor : null,
            borderRadius: BorderRadius.circular(999),
            border: widget.outline
                ? Border.all(
                    color: _active ? Pal.olive : ctx.lineColor,
                    width: _active ? 1.6 : 1,
                  )
                : null,
            boxShadow: widget.outline
                ? null
                : [
                    BoxShadow(
                      color: base.withValues(alpha: _active ? .42 : .28),
                      blurRadius: _active ? 22 : 16,
                      offset: Offset(0, _active ? 10 : 7),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              onTapDown: (_) => setState(() => _active = true),
              onTapUp: (_) => setState(() => _active = false),
              onTapCancel: () => setState(() => _active = false),
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 15,
                  horizontal: 14,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      widget.icon ?? Icons.arrow_forward_rounded,
                      size: 18,
                      color: fg,
                    ),
                    const SizedBox(width: 9),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          widget.text,
                          maxLines: 1,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            color: fg,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Premium input used by every form in the app: bold label above,
/// roomy field, teal focus ring (theme), helper text under.
class TInput extends StatelessWidget {
  const TInput(
    this.label, {
    super.key,
    this.controller,
    this.validator,
    this.keyboardType,
    this.maxLines = 1,
    this.obscure = false,
    this.hint,
    this.helper,
    this.icon,
    this.maxLength,
  });
  final String label;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final int maxLines;
  final bool obscure;
  final String? hint;
  final String? helper;
  final IconData? icon;
  final int? maxLength;
  @override
  Widget build(BuildContext ctx) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: ctx.inkColor,
            letterSpacing: .1,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          maxLines: maxLines,
          obscureText: obscure,
          maxLength: maxLength,
          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: hint ?? label,
            hintStyle: TextStyle(
              color: ctx.mutedColor.withValues(alpha: .75),
              fontWeight: FontWeight.w500,
            ),
            prefixIcon: icon == null
                ? null
                : Icon(icon, color: Pal.tealDeep, size: 21),
          ),
        ),
        if (helper != null) ...[
          const SizedBox(height: 6),
          Text(
            helper!,
            style: TextStyle(fontSize: 12.5, color: ctx.mutedColor),
          ),
        ],
      ],
    ),
  );
}

String? requiredText(String? s) =>
    s == null || s.trim().isEmpty ? 'This field is required' : null;
String? positivePrice(String? s) {
  final value = int.tryParse((s ?? '').trim());
  return value == null || value <= 0 ? 'Enter an amount greater than 0' : null;
}

class TPage extends StatelessWidget {
  const TPage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle = '',
    this.tag = 'TALAASH / EXPLORE',
    this.actions = const [],
    this.nav = true,
    this.hero = true,
    this.scrollController,
  });

  final String title, subtitle, tag;
  final List<Widget> children, actions;
  final bool nav, hero;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final store = TalaashScope.of(context);
    // Signed-out and auth screens get no drawer/search/notifications:
    // there is no account data behind them yet.
    const authRoutes = {
      '/splash',
      '/welcome',
      '/role_selection',
      '/sign_in',
      '/sign_up',
      '/email_verification',
      '/forgot_password',
      '/onboarding',
    };
    final routeName = ModalRoute.of(context)?.settings.name;
    final showChrome = store.signedIn && !authRoutes.contains(routeName);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 66,
        titleSpacing: 8,
        title: Row(
          children: [
            const TalaashLogo(size: 36),
            const SizedBox(width: 9),
            const Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      'talaash',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.8,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Text(
                    '.',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      color: Pal.accentGold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (showChrome) ...[
            ...actions,
            IconButton(
              tooltip: 'Search across Talaash',
              onPressed: () =>
                  showSearch(context: context, delegate: TalaashSearch(store)),
              icon: const Icon(Icons.search_rounded),
            ),
            IconButton(
              tooltip: 'Notifications',
              onPressed: () => Nav.go(context, 'notifications'),
              icon: Badge(
                isLabelVisible: store.alerts.isNotEmpty,
                label: Text('${store.alerts.length}'),
                child: const Icon(Icons.notifications_none_rounded),
              ),
            ),
            Builder(
              builder: (menuContext) => IconButton(
                tooltip: 'Account menu',
                onPressed: () => Scaffold.of(menuContext).openDrawer(),
                icon: avatar(
                  store.name.isEmpty ? 'Talaash' : store.name,
                  radius: 17,
                  photoUrl: store.photoUrl.isEmpty ? null : store.photoUrl,
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
        ],
      ),
      drawer: showChrome ? _accountDrawer(context, store) : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 17, 20, 36),
              children: [
                if (hero) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 22),
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
                    decoration: BoxDecoration(
                      gradient: Pal.heroGradient,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: Pal.purple.withValues(alpha: .35),
                          blurRadius: 28,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -34,
                          top: -44,
                          child: Container(
                            width: 130,
                            height: 130,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Pal.tealBright.withValues(alpha: .35),
                                width: 16,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: 26,
                          bottom: -8,
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              gradient: Pal.goldGradient,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 20,
                                  height: 3.5,
                                  decoration: BoxDecoration(
                                    gradient: Pal.goldGradient,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    tag.toUpperCase(),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Pal.tealBright,
                                      letterSpacing: 2.2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              title,
                              style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: -1.3,
                                height: 1.08,
                              ),
                            ),
                            if (subtitle.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(
                                subtitle,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  color: Color(0xFFBFD3EA),
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                if (showChrome && store.verificationPending)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Pal.lilac,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Pal.tealDeep.withValues(alpha: .35),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.hourglass_top_rounded,
                          color: Pal.tealDeep,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            store.verificationBanner,
                            style: const TextStyle(
                              color: Pal.purple,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (store.lastWriteError != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDECEA),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF5C6C0)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: Color(0xFFB3261E),
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            store.lastWriteError!,
                            style: const TextStyle(
                              color: Color(0xFF7A1F1A),
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Dismiss',
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: Color(0xFFB3261E),
                          ),
                          onPressed: () {
                            store.lastWriteError = null;
                            store.refresh();
                          },
                        ),
                      ],
                    ),
                  ),
                ...children,
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: nav && store.signedIn
          ? SafeArea(
              top: false,
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                decoration: BoxDecoration(
                  gradient: Pal.brandGradient,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: Pal.purple.withValues(alpha: .40),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (final item in _tabs(store.role))
                      Expanded(
                        child: Builder(
                          builder: (ctx) {
                            final selected =
                                ModalRoute.of(ctx)?.settings.name ==
                                '/${item.$2}';
                            return InkWell(
                              onTap: () => Nav.replace(context, item.$2),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 4,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  gradient: selected ? Pal.oliveGradient : null,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      item.$3,
                                      color: selected
                                          ? Pal.plumDeep
                                          : const Color(0xFF93A7C4),
                                      size: 22,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.$1,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: selected
                                            ? FontWeight.w900
                                            : FontWeight.w600,
                                        color: selected
                                            ? Pal.plumDeep
                                            : const Color(0xFF93A7C4),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  Widget _accountDrawer(BuildContext context, TalaashStore store) {
    final roleLabel = store.role == 'client'
        ? 'Client'
        : store.role == 'admin'
        ? 'Admin'
        : 'Student';
    final items = <(IconData, String, String)>[
      if (store.role == 'client')
        (Icons.person_outline, 'My profile', 'client_profile')
      else if (store.role == 'admin')
        (Icons.dashboard_outlined, 'Dashboard', 'admin_dashboard')
      else
        (Icons.person_outline, 'My profile', 'my_profile'),
      if (store.role == 'student') ...[
        (Icons.school_outlined, 'Opportunities', 'opportunities'),
        (Icons.work_outline, 'My gigs', 'my_gigs'),
        (Icons.folder_outlined, 'Portfolio', 'portfolio'),
        (Icons.bookmark_border, 'Saved items', 'saved_items'),
        (Icons.school_outlined, 'Skill endorsements', 'endorsements'),
        (Icons.auto_graph_outlined, 'Gig analytics', 'gig_analytics'),
        (Icons.workspace_premium_outlined, 'Talaash Premium', 'premium_plans'),
      ],
      if (store.role == 'client') ...[
        (Icons.work_outline, 'My projects', 'my_projects'),
        (Icons.school_outlined, 'My opportunities', 'my_opportunities'),
        (Icons.add_rounded, 'Post opportunity', 'post_opportunity'),
      ],
      // Both roles buy AND sell (gig buyer = applicant, project
      // seller = applicant), so both get the full application +
      // payments navigation regardless of their signup role.
      if (store.role == 'student' || store.role == 'client') ...[
        (
          Icons.inbox_outlined,
          'Applications received',
          'applications_received',
        ),
        (Icons.assignment_outlined, 'My applications', 'my_applications'),
        (Icons.payments_outlined, 'Payments', 'payments_overview'),
      ],
      if (store.role == 'admin') ...[
        (Icons.people_outline, 'Users', 'users_management'),
        (Icons.flag_outlined, 'Reports', 'reports_center'),
        (
          Icons.verified_outlined,
          'Payment verification',
          'payment_verification',
        ),
        (
          Icons.school_outlined,
          'Endorsements & Premium',
          'admin_product_queue',
        ),
        (
          Icons.shield_outlined,
          'Opportunity moderation',
          'admin_opportunities',
        ),
      ],
      (Icons.notifications_none_rounded, 'Notifications', 'notifications'),
      (
        Icons.settings_outlined,
        'Settings',
        store.role == 'admin' ? 'platform_settings' : 'settings',
      ),
    ];
    return Drawer(
      child: SafeArea(
        child: ListView(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(14, 14, 14, 6),
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
              decoration: BoxDecoration(
                gradient: Pal.heroGradient,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  avatar(
                    store.name.isEmpty ? 'Talaash' : store.name,
                    radius: 26,
                    photoUrl: store.photoUrl.isEmpty ? null : store.photoUrl,
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.name.isEmpty ? 'Talaash user' : store.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        if (store.email.isNotEmpty)
                          Text(
                            store.email,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFFC5BFCA),
                            ),
                          ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: Pal.goldGradient,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            roleLabel,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Pal.plumDeep,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            for (final item in items)
              ListTile(
                leading: Icon(item.$1, color: Pal.tealDeep),
                title: Text(item.$2),
                onTap: () {
                  final nav = Navigator.of(context);
                  nav.pop();
                  nav.pushNamed('/${item.$3}');
                },
              ),
            const Divider(),
            ListTile(
              leading: const Icon(
                Icons.logout_rounded,
                color: Colors.redAccent,
              ),
              title: const Text('Sign out'),
              onTap: () => confirmSignOut(context),
            ),
          ],
        ),
      ),
    );
  }

  List<(String, String, IconData)> _tabs(String role) {
    if (role == 'admin') {
      return [
        ('Home', 'admin_dashboard', Icons.dashboard_outlined),
        ('Users', 'users_management', Icons.people_outline),
        ('Reports', 'reports_center', Icons.flag_outlined),
        ('Settings', 'platform_settings', Icons.settings_outlined),
      ];
    }
    if (role == 'client') {
      return [
        ('Home', 'client_home', Icons.home_outlined),
        ('Projects', 'my_projects', Icons.work_outline),
        ('Talent', 'talent_search', Icons.search),
        ('Chat', 'client_messages', Icons.chat_bubble_outline),
      ];
    }
    return [
      ('Feed', 'student_home', Icons.home_outlined),
      ('Projects', 'my_projects', Icons.work_outline),
      ('Gigs', 'discover_gigs', Icons.grid_view_outlined),
      ('Network', 'people_discovery', Icons.people_outline),
      ('Messages', 'messages', Icons.chat_bubble_outline),
    ];
  }
}

class StatTile extends StatelessWidget {
  const StatTile(
    this.value,
    this.label, {
    super.key,
    this.icon = Icons.auto_graph,
  });
  final String value, label;
  final IconData icon;
  @override
  Widget build(BuildContext ctx) => Expanded(
    child: Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: Pal.heroGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: Pal.softShadow(ctx.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Pal.tealBright),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: -.6,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: Color(0xFFC5BFCA)),
          ),
        ],
      ),
    ),
  );
}

class HeroBanner extends StatelessWidget {
  const HeroBanner({
    super.key,
    required this.heading,
    required this.caption,
    required this.cta,
    required this.onTap,
  });
  final String heading, caption, cta;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext ctx) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.0, end: 1.0),
    duration: const Duration(milliseconds: 580),
    curve: Curves.easeOutCubic,
    builder: (context, value, child) => Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, (1 - value) * 16),
        child: child,
      ),
    ),
    child: Container(
      margin: const EdgeInsets.only(bottom: 22),
      height: 286,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: Pal.plumDeep,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/hero.jpg', fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xEB050D1A),
                  Color(0x990A2A52),
                  Color(0x00065A5E),
                ],
                stops: [0, .62, 1],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'A NEW DAY. NEW POSSIBILITIES.',
                  style: TextStyle(
                    fontSize: 10,
                    color: Pal.tealBright,
                    letterSpacing: 2.2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(
                  width: 255,
                  child: Text(
                    heading,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 29,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                      letterSpacing: -.5,
                    ),
                  ),
                ),
                SizedBox(
                  width: 255,
                  child: Text(
                    caption,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFD7E6F5),
                      height: 1.35,
                      fontSize: 13,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TButton(
                    cta,
                    onTap: onTap,
                    icon: Icons.arrow_outward_rounded,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget sectionHeader(String value, [String? action, VoidCallback? onTap]) =>
    Padding(
      padding: const EdgeInsets.only(top: 7, bottom: 14),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 22,
            decoration: BoxDecoration(
              gradient: Pal.oliveGradient,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: tTitle(value, size: 21)),
          if (action != null) TextButton(onPressed: onTap, child: Text(action)),
        ],
      ),
    );
Widget tag(String label) => Builder(
  builder: (ctx) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: ctx.lilacColor,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 11,
        color: ctx.isDark ? Pal.tealBright : Pal.tealDeep,
        fontWeight: FontWeight.w800,
      ),
    ),
  ),
);
Widget verifiedTick({double size = 17}) => Tooltip(
  message: 'Verified by Talaash admin',
  child: Icon(Icons.verified_rounded, size: size, color: Color(0xFF1D9BF0)),
);
Widget avatar(String name, {double radius = 23, String? photoUrl}) =>
    Portrait(name, radius: radius, photoUrl: photoUrl);

/// Opens a member profile by uid (own uid -> my profile).
void openProfileByUid(BuildContext ctx, String? uid) {
  final s = TalaashScope.of(ctx);
  if (uid == null || uid.isEmpty) return;
  if (uid == s.uid) {
    Nav.go(ctx, 'my_profile');
    return;
  }
  for (final m in s.members) {
    if (m.uid == uid) {
      s.activeMemberId = m.id;
      Nav.go(ctx, 'talent_profile');
      return;
    }
  }
}

Widget clickableAvatar(
  BuildContext ctx,
  String name, {
  double radius = 20,
  String? photoUrl,
  String? uid,
}) => InkWell(
  onTap: uid == null ? null : () => openProfileByUid(ctx, uid),
  borderRadius: BorderRadius.circular(radius),
  child: avatar(name, radius: radius, photoUrl: photoUrl),
);
Widget categoryChips(BuildContext ctx, {String? selected}) {
  final s = TalaashScope.of(ctx);
  return Wrap(
    spacing: 7,
    runSpacing: 6,
    children: [
      for (final v in [
        'All',
        'Development',
        'Design',
        'AI & Data',
        'Writing',
        'Marketing',
      ])
        ChoiceChip(
          label: Text(v),
          selected: (selected ?? s.category) == v,
          onSelected: (_) {
            s.category = v;
            s.refresh();
          },
        ),
    ],
  );
}

/// Edit dialog for my own post: text + kind, spam checks in the
/// store. Media stays as published.
Future<void> editPostDialog(BuildContext ctx, TPost p) async {
  final s = TalaashScope.of(ctx);
  final controller = TextEditingController(text: p.text);
  var kind = ['Update', 'Photo', 'Project'].contains(p.kind)
      ? p.kind
      : 'Update';
  String? error;
  final saved = await showDialog<bool>(
    context: ctx,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (dialogCtx, setState) => AlertDialog(
        title: const Text('Edit post'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: 'Post text',
                errorText: error,
              ),
              onChanged: (_) {
                if (error != null) setState(() => error = null);
              },
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                for (final k in ['Update', 'Photo', 'Project'])
                  ChoiceChip(
                    label: Text(k),
                    selected: kind == k,
                    onSelected: (_) => setState(() => kind = k),
                  ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final result = s.editPost(p, controller.text, kind);
              if (result != null) {
                setState(() => error = result);
                return;
              }
              Navigator.pop(dialogCtx, true);
            },
            child: const Text('Save changes'),
          ),
        ],
      ),
    ),
  );
  controller.dispose();
  if (saved == true && ctx.mounted) toast(ctx, 'Post updated');
}

/// Report dialog for someone else's post: a reason is required and
/// lands in reports/{id} as a pending report for admin review.
Future<void> reportPostDialog(BuildContext ctx, TPost p) async {
  final s = TalaashScope.of(ctx);
  const reasons = [
    'Spam',
    'Scam or fraud',
    'Harassment',
    'Inappropriate content',
    'Other',
  ];
  var reason = reasons.first;
  final details = TextEditingController();
  final submitted = await showDialog<bool>(
    context: ctx,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (dialogCtx, setState) => AlertDialog(
        title: const Text('Report post'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Why are you reporting this post? An admin will review it.',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in reasons)
                  ChoiceChip(
                    label: Text(r),
                    selected: reason == r,
                    onSelected: (_) => setState(() => reason = r),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: details,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Details (optional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Submit report'),
          ),
        ],
      ),
    ),
  );
  final extra = details.text.trim();
  details.dispose();
  if (submitted != true || !ctx.mounted) return;
  final error = s.reportPost(p, extra.isEmpty ? reason : '$reason — $extra');
  toast(ctx, error ?? 'Report submitted. Our team will review this post.');
}

Widget postTile(BuildContext ctx, TPost p) {
  final s = TalaashScope.of(ctx);
  final mine = s.isOwnPost(p);
  final roleLabel = switch (s.postAuthorRole(p)) {
    'student' => 'Student',
    'client' => 'Client',
    _ => '',
  };
  return TCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            clickableAvatar(
              ctx,
              p.author,
              uid: p.ownerId,
              photoUrl: s.members
                  .where((m) => m.uid == p.ownerId)
                  .firstOrNull
                  ?.photoUrl,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.author,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  secondary(
                    [
                      p.kind,
                      if (roleLabel.isNotEmpty) roleLabel,
                      if (p.editedAt != null) 'Edited',
                    ].join(' · '),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'save') {
                  s.togglePostSave(p);
                } else if (v == 'edit') {
                  await editPostDialog(ctx, p);
                } else if (v == 'report') {
                  await reportPostDialog(ctx, p);
                } else if (v == 'remove') {
                  final ok = await showDialog<bool>(
                    context: ctx,
                    builder: (d) => AlertDialog(
                      title: const Text('Delete post?'),
                      content: const Text(
                        'This post will be removed from the feed. This cannot be undone.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(d, false),
                          child: const Text('Keep post'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(d, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true && ctx.mounted) {
                    s.deletePost(p);
                    toast(ctx, 'Post deleted');
                  }
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'save',
                  child: Text(p.saved ? 'Unsave' : 'Save'),
                ),
                if (mine)
                  const PopupMenuItem(value: 'edit', child: Text('Edit post')),
                if (mine)
                  const PopupMenuItem(value: 'remove', child: Text('Delete')),
                if (!mine)
                  PopupMenuItem(
                    value: 'report',
                    enabled: !s.hasReportedPost(p),
                    child: Text(
                      s.hasReportedPost(p) ? 'Reported' : 'Report post',
                    ),
                  ),
              ],
            ),
          ],
        ),
        if (p.originalAuthor != null && p.originalAuthor!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.repeat_rounded, size: 15, color: Pal.muted),
              const SizedBox(width: 6),
              secondary('Reposted from ${p.originalAuthor}'),
            ],
          ),
        ],
        const SizedBox(height: 15),
        Text(p.text, style: const TextStyle(fontSize: 16, height: 1.5)),
        if (p.mediaUrl != null && p.mediaUrl!.isNotEmpty) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.network(
              p.mediaUrl!,
              fit: BoxFit.cover,
              width: double.infinity,
              height: 200,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ] else if (p.mediaBytes != null) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(
              p.mediaBytes!,
              fit: BoxFit.cover,
              width: double.infinity,
              height: 200,
            ),
          ),
        ] else if (p.kind == 'Photo' || p.kind == 'Project') ...[
          const SizedBox(height: 12),
          const NetworkCover(category: 'Design', height: 165),
        ],
        if (p.kind == 'Video' && p.mediaName != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ctx.lilacColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.movie_creation_outlined, color: Pal.purple),
                const SizedBox(width: 10),
                Expanded(child: Text(p.mediaName!)),
              ],
            ),
          ),
        ],
        const SizedBox(height: 13),
        Wrap(
          spacing: 6,
          children: [
            TextButton.icon(
              onPressed: () => s.toggleLike(p),
              icon: Icon(
                p.liked ? Icons.favorite : Icons.favorite_border,
                size: 19,
                color: p.liked ? Colors.redAccent : Pal.muted,
              ),
              label: Text('${p.likes} Likes'),
            ),
            TextButton.icon(
              onPressed: () {
                s.activePostId = p.id;
                Nav.go(ctx, 'post_details');
              },
              icon: const Icon(Icons.mode_comment_outlined, size: 19),
              label: Text('${p.comments.length} Comments'),
            ),
            TextButton.icon(
              onPressed: () {
                s.repost(p);
                toast(ctx, 'Reposted to your feed');
              },
              icon: const Icon(
                Icons.repeat_rounded,
                size: 19,
                color: Pal.muted,
              ),
              label: Text('${p.reposts} Reposts'),
            ),
            IconButton(
              tooltip: 'Bookmark',
              onPressed: () => s.togglePostSave(p),
              icon: Icon(p.saved ? Icons.bookmark : Icons.bookmark_border),
            ),
          ],
        ),
        if (p.likedBy.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              for (final likerId in p.likedBy.take(8))
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: clickableAvatar(
                    ctx,
                    likerId == s.uid
                        ? s.name
                        : (s.members
                                  .where((m) => m.uid == likerId)
                                  .firstOrNull
                                  ?.name ??
                              'Talaash user'),
                    radius: 13,
                    uid: likerId,
                    photoUrl: likerId == s.uid
                        ? (s.photoUrl.isEmpty ? null : s.photoUrl)
                        : s.members
                              .where((m) => m.uid == likerId)
                              .firstOrNull
                              ?.photoUrl,
                  ),
                ),
              secondary('liked this'),
            ],
          ),
        ],
      ],
    ),
  );
}

Widget gigTile(BuildContext ctx, TGig g) {
  final s = TalaashScope.of(ctx);
  return TCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NetworkCover(category: g.category, height: 138, imageUrl: g.imageUrl),
        const SizedBox(height: 13),
        Row(
          children: [
            tag(g.category),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                gradient: Pal.goldGradient,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'PKR ${g.price}',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: Pal.plumDeep,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        tTitle(g.title, size: 19),
        const SizedBox(height: 6),
        secondary(g.description),
        const SizedBox(height: 13),
        Row(
          children: [
            avatar(g.owner, radius: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                g.views > 0 ? '${g.owner} · ${g.views} views' : g.owner,
              ),
            ),
            IconButton(
              tooltip: 'Save gig',
              onPressed: () => s.toggleGigSave(g),
              icon: Icon(g.saved ? Icons.bookmark : Icons.bookmark_border),
            ),
            TButton(
              'View',
              onTap: () {
                s.activeGigId = g.id;
                Nav.go(ctx, 'gig_details');
              },
              icon: Icons.arrow_forward,
            ),
          ],
        ),
      ],
    ),
  );
}

Widget projectTile(BuildContext ctx, TProject p) {
  final s = TalaashScope.of(ctx);
  return TCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [tag(p.category), const Spacer(), tag(p.status)]),
        const SizedBox(height: 12),
        tTitle(p.title, size: 19),
        const SizedBox(height: 6),
        secondary(p.description),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                'PKR ${p.budget}',
                style: const TextStyle(
                  color: Pal.tealDeep,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Save project',
              onPressed: () => s.toggleProjectSave(p),
              icon: Icon(
                s.savedProjects.contains(p.id)
                    ? Icons.bookmark
                    : Icons.bookmark_outline,
              ),
            ),
            TButton(
              'Details',
              onTap: () {
                s.activeProjectId = p.id;
                Nav.go(ctx, 'project_details');
              },
              icon: Icons.chevron_right,
            ),
          ],
        ),
      ],
    ),
  );
}

Widget memberTile(BuildContext ctx, TMember m) {
  final s = TalaashScope.of(ctx);
  return TCard(
    child: Row(
      children: [
        avatar(m.name, photoUrl: m.photoUrl),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      m.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (m.verified) ...[const SizedBox(width: 5), verifiedTick()],
                ],
              ),
              secondary(
                '${m.skill} · Semester ${m.semester} · ${m.sellerLevel.label}${m.premium ? ' · Premium' : ''}${m.followers > 0 ? ' · ${m.followers} followers' : ''}',
              ),
              if (m.ratingCount > 0)
                Row(
                  children: [
                    ratingStars(m.ratingAverage, size: 15),
                    const SizedBox(width: 6),
                    Text(
                      '${m.ratingAverage.toStringAsFixed(1)} (${m.ratingCount})',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              Text(
                'From PKR ${m.rate}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Pal.tealDeep,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {
            s.activeMemberId = m.id;
            Nav.go(ctx, 'talent_profile');
          },
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    ),
  );
}

/// Profile completeness progress card; tap goes to Edit Profile.
class ProfileCompletenessCard extends StatelessWidget {
  const ProfileCompletenessCard({
    super.key,
    required this.percent,
    required this.onTap,
    this.missingSteps = const [],
  });
  final int percent;
  final VoidCallback onTap;

  /// Sections still missing (store.profileMissingSteps), shown as
  /// the next concrete steps instead of generic advice.
  final List<String> missingSteps;
  @override
  Widget build(BuildContext context) {
    final complete = percent >= 100;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(23),
      child: TCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  complete
                      ? Icons.verified_outlined
                      : Icons.person_outline_rounded,
                  color: Pal.tealDeep,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: tTitle(
                    complete
                        ? 'Profile 100% complete'
                        : 'Profile $percent% complete',
                    size: 17,
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: percent / 100,
                minHeight: 9,
                backgroundColor: context.lilacColor,
                color: Pal.olive,
              ),
            ),
            const SizedBox(height: 10),
            secondary(
              complete
                  ? 'Every section is filled in. Keep it fresh as you learn and build.'
                  : missingSteps.isEmpty
                  ? 'Add a photo, about, skills and portfolio work so clients can trust and hire you.'
                  : 'Next: ${missingSteps.take(3).join(' · ')}${missingSteps.length > 3 ? ' · and ${missingSteps.length - 3} more' : ''}',
            ),
          ],
        ),
      ),
    );
  }
}

/// Star row for ratings (average may be fractional).
Widget ratingStars(double average, {double size = 18}) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 1; i <= 5; i++)
      Icon(
        average >= i
            ? Icons.star_rounded
            : (average >= i - 0.5
                  ? Icons.star_half_rounded
                  : Icons.star_border_rounded),
        size: size,
        color: const Color(0xFFE3A008),
      ),
  ],
);

/// "The people behind Talaash" — same team photos and copy as
/// talaash.microx.tech. Responsive: 3 columns on wide screens,
/// horizontal cards on phones.
class TeamSection extends StatelessWidget {
  const TeamSection({super.key});
  // Names only — no CEO/Co-Founder titles.
  static const _team = [
    ('assets/team/ch-aliraza.png', 'Ali Raza'),
    ('assets/team/maheen-noor.png', 'Maheen Noor'),
    ('assets/team/amta-hafeez.png', 'Amta Hafeez'),
  ];
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        smallLabel('THE PEOPLE BEHIND TALAASH'),
        tTitle('Small team. Big belief.', size: 24),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth > 560;
            final cardWidth = wide ? (constraints.maxWidth - 24) / 3 : 150.0;
            final cards = [
              for (final member in _team)
                SizedBox(
                  width: cardWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: AspectRatio(
                          aspectRatio: 4 / 5,
                          child: Image.asset(
                            member.$1,
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                            errorBuilder: (_, _, _) =>
                                Container(color: Pal.lilac),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        member.$2,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
            ];
            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  cards[0],
                  const SizedBox(width: 12),
                  cards[1],
                  const SizedBox(width: 12),
                  cards[2],
                ],
              );
            }
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  cards[0],
                  const SizedBox(width: 12),
                  cards[1],
                  const SizedBox(width: 12),
                  cards[2],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
