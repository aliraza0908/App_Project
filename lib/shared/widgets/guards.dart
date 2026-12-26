import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/router.dart';
import '../../core/theme.dart';
import '../../data/store.dart';
import 'pieces.dart';

/// Shared audit-fix helpers: destructive-action confirmation, a
/// loading-aware primary button, and the admin role guard. Kept out
/// of pieces.dart so every screen can use them consistently.

/// Asks before a destructive / irreversible action. Returns true only
/// when the user explicitly confirms.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = true,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: Colors.red.shade600)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Primary button that disables itself and shows a spinner while
/// [busy] — a loading action can never be tapped twice.
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.onTap,
    this.busy = false,
    this.icon,
    this.outline = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool busy;
  final IconData? icon;
  final bool outline;

  @override
  Widget build(BuildContext context) {
    final enabled = !busy && onTap != null;
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: enabled ? onTap : null,
        style: FilledButton.styleFrom(
          backgroundColor: outline ? context.surfaceColor : Pal.olive,
          foregroundColor: outline ? context.inkColor : Pal.plumDeep,
          disabledBackgroundColor: (outline ? context.surfaceColor : Pal.olive)
              .withValues(alpha: .55),
          disabledForegroundColor: (outline ? context.inkColor : Pal.plumDeep)
              .withValues(alpha: .7),
          side: outline ? BorderSide(color: context.lineColor) : null,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        icon: busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Pal.plumDeep,
                ),
              )
            : Icon(icon ?? Icons.arrow_forward_rounded, size: 18),
        label: Text(
          busy ? 'Please wait…' : label,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
        ),
      ),
    );
  }
}

/// Role guard for every admin screen. A signed-in non-admin never sees
/// admin content — only an access notice with a way back home. While
/// the profile (and therefore the role) is still loading, a spinner
/// shows instead of flashing the denial at a real admin.
class AdminGuard extends StatefulWidget {
  const AdminGuard({super.key, required this.child});
  final Widget child;

  @override
  State<AdminGuard> createState() => _AdminGuardState();
}

class _AdminGuardState extends State<AdminGuard> {
  Timer? _grace;

  @override
  void initState() {
    super.initState();
    // Role arrives with the profile document; give it a few seconds
    // before deciding, so a real admin is not bounced on slow data.
    _grace = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _grace?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    if (s.role == 'admin') return widget.child;
    final waiting = s.loading && (_grace?.isActive ?? false);
    if (waiting) {
      return const TPage(
        title: 'Admin',
        tag: 'ADMIN',
        children: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }
    return TPage(
      title: 'Admin access only',
      subtitle: 'This area is restricted to Talaash administrators.',
      tag: 'ADMIN / RESTRICTED',
      children: [
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.shield_outlined, size: 36, color: Pal.tealDeep),
              const SizedBox(height: 12),
              secondary(
                'Your account does not have admin access. Admin access is assigned by the Talaash team in Firebase Console (users/{uid}.role = "admin").',
              ),
            ],
          ),
        ),
        TButton(
          'Back to home',
          icon: Icons.home_outlined,
          onTap: () => Nav.replace(
            context,
            s.role == 'client' ? 'client_home' : 'student_home',
          ),
        ),
      ],
    );
  }
}

/// Relative time label for notifications ("2h ago", "3d ago", date).
String relativeTime(DateTime? value) {
  if (value == null) return '';
  final diff = DateTime.now().difference(value);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${value.day}/${value.month}/${value.year}';
}
