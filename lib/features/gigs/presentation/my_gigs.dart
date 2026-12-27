import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../domain/entities/gig.dart';
import 'gigs_view_model.dart';
import '../../../shared/widgets/pieces.dart';

/// READ + DELETE: real-time list of the signed-in user's gigs.
class MyGigsPage extends StatefulWidget {
  const MyGigsPage({super.key});
  @override
  State<MyGigsPage> createState() => _MyGigsPageState();
}

class _MyGigsPageState extends State<MyGigsPage> {
  GigsViewModel get _vm => TalaashScope.gigs(context);
  final _search = TextEditingController();
  Stream<List<Gig>>? _stream;
  String _query = '';
  String _category = 'All';
  String _status = 'All';
  String? _busyGigId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Gig g) {
    final text = '${g.title} ${g.description}'.toLowerCase();
    if (_query.isNotEmpty && !text.contains(_query)) return false;
    if (_category != 'All' && g.category != _category) return false;
    if (_status == 'Active' && !g.isActive) return false;
    if (_status == 'Paused' && g.isActive) return false;
    return true;
  }

  void _openEdit(Gig g) => Nav.open(context, 'edit_gig', g);

  Future<void> _toggleActive(Gig g) async {
    if (_busyGigId != null) return;
    setState(() => _busyGigId = g.id);
    try {
      await _vm.setGigActive(g, !g.isActive);
      if (mounted) {
        toast(
          context,
          g.isActive
              ? 'Gig paused — hidden from clients'
              : 'Gig resumed — visible to clients',
        );
      }
    } on GigException catch (e) {
      if (mounted) toast(context, e.message);
    } catch (_) {
      if (mounted)
        toast(context, 'Could not update the gig. Please try again.');
    } finally {
      if (mounted) setState(() => _busyGigId = null);
    }
  }

  /// Asks for confirmation, then deletes. Returns true when deleted.
  Future<bool> _delete(Gig g) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this gig?'),
        content: Text(
          '“${g.title}” will be permanently deleted. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade600),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return false;
    try {
      await _vm.deleteGig(g.id);
      if (mounted) toast(context, 'Gig deleted');
      return true;
    } on GigException catch (e) {
      if (mounted) toast(context, e.message);
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return TPage(
      title: 'My gigs',
      subtitle: 'Create, update and manage the services you offer.',
      tag: 'STUDENT / MY GIGS',
      children: [
        SizedBox(
          width: double.infinity,
          child: TButton(
            'Create new gig',
            icon: Icons.add,
            onTap: () => Nav.go(context, 'create_gig'),
          ),
        ),
        space,
        TextField(
          controller: _search,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: 'Search by title or description',
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _search.clear();
                      setState(() => _query = '');
                    },
                  ),
          ),
          onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final c in ['All', ...gigCategories])
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: ChoiceChip(
                    label: Text(c),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          children: [
            for (final st in ['All', 'Active', 'Paused'])
              ChoiceChip(
                avatar: st == 'All'
                    ? null
                    : Icon(
                        st == 'Active'
                            ? Icons.circle
                            : Icons.pause_circle_outline,
                        size: 14,
                      ),
                label: Text(st == 'All' ? 'Any status' : st),
                selected: _status == st,
                onSelected: (_) => setState(() => _status = st),
              ),
          ],
        ),
        space,
        StreamBuilder<List<Gig>>(
          stream: _stream ??= _vm.watchMyGigs(),
          builder: (context, snap) {
            if (snap.hasError) {
              final signedIn = _vm.isSignedIn;
              return _InfoBox(
                icon: Icons.cloud_off_outlined,
                message: GigsViewModel.friendlyMessage(snap.error!),
                actionLabel: signedIn ? 'Try again' : 'Sign in',
                onAction: () {
                  if (signedIn) {
                    setState(() => _stream = _vm.watchMyGigs());
                  } else {
                    Nav.replace(context, 'sign_in');
                  }
                },
              );
            }
            if (!snap.hasData) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final all = snap.data!;
            if (all.isEmpty) {
              return const _InfoBox(
                icon: Icons.work_outline,
                message:
                    'You have no gigs yet. Tap “Create new gig” to add your first one.',
              );
            }
            final visible = all.where(_matches).toList();
            if (visible.isEmpty) {
              return const _InfoBox(
                icon: Icons.search_off,
                message: 'No gigs match your search or filters.',
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: secondary(
                    'Showing ${visible.length} of ${all.length} · swipe left to delete',
                  ),
                ),
                for (final g in visible) _gigCard(g),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _gigCard(Gig g) {
    final updated = g.updatedAt;
    return Dismissible(
      key: ValueKey(g.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(23),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      // The stream removes the card after a successful delete,
      // so the Dismissible itself never removes it.
      confirmDismiss: (_) async {
        await _delete(g);
        return false;
      },
      child: GestureDetector(
        onTap: () => _openEdit(g),
        child: TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  tag(g.category),
                  const SizedBox(width: 6),
                  _StatusBadge(active: g.isActive),
                  const Spacer(),
                  PopupMenuButton<String>(
                    tooltip: 'Gig options',
                    onSelected: (v) {
                      if (v == 'edit') {
                        _openEdit(g);
                      } else if (v == 'toggle') {
                        _toggleActive(g);
                      } else {
                        _delete(g);
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: ListTile(
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Edit'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'toggle',
                        child: ListTile(
                          leading: Icon(
                            g.isActive
                                ? Icons.pause_circle_outline
                                : Icons.play_circle_outline,
                          ),
                          title: Text(g.isActive ? 'Pause gig' : 'Resume gig'),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: ListTile(
                          leading: Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                          ),
                          title: Text('Delete'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              tTitle(g.title, size: 18),
              const SizedBox(height: 4),
              Text(
                g.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Pal.muted, height: 1.4),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'PKR ${g.price}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Pal.purple,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Icon(Icons.schedule, size: 16, color: Pal.muted),
                  const SizedBox(width: 4),
                  Text(
                    '${g.deliveryDays} ${g.deliveryDays == 1 ? 'day' : 'days'}',
                  ),
                  const Spacer(),
                  Text(
                    updated == null
                        ? 'Saving…'
                        : 'Updated ${updated.day}/${updated.month}/${updated.year}',
                    style: const TextStyle(fontSize: 12, color: Pal.muted),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _busyGigId == g.id ? null : () => _toggleActive(g),
                  icon: _busyGigId == g.id
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          g.isActive
                              ? Icons.pause_circle_outline
                              : Icons.play_circle_outline,
                          size: 18,
                        ),
                  label: Text(g.isActive ? 'Pause gig' : 'Resume gig'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.active});
  final bool active;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: active ? const Color(0xFFE4EBD9) : const Color(0xFFF1E6DA),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      active ? 'Active' : 'Paused',
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: active ? Pal.olive : Pal.gold,
      ),
    ),
  );
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => TCard(
    child: Column(
      children: [
        Icon(icon, size: 40, color: Pal.purple),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Pal.muted, height: 1.5),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 12),
          TButton(actionLabel!, icon: Icons.refresh, onTap: onAction!),
        ],
      ],
    ),
  );
}
