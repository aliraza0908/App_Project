import '../../../shared/pick_photo.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/university_field.dart';
import '../domain/linkedin_profile.dart';

/// LinkedIn-style profile building blocks shared by My Profile and
/// the public talent profile: uploadable cover banner (branded
/// gradient by default), Open-to-work card + editor, private
/// dashboard, suggested prompts, contact-info dialog, Add-section
/// sheet and the "..." menu actions (copy link, save PDF CV).
/// Navy/teal/gold only, flat — no 3D.

/// Cover banner: the uploaded image when set, otherwise the
/// branded navy/teal gradient with the TALAASH wordmark. On the
/// own profile a camera button uploads / removes the banner.
class ProfileCover extends StatelessWidget {
  const ProfileCover({
    super.key,
    required this.coverUrl,
    this.editable = false,
    this.height = 132,
  });
  final String coverUrl;
  final bool editable;
  final double height;

  Future<void> _changeCover(BuildContext context) async {
    final store = TalaashScope.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add_photo_alternate_outlined),
              title: Text(
                coverUrl.isEmpty ? 'Upload cover photo' : 'Change cover photo',
              ),
              onTap: () => Navigator.pop(ctx, 'upload'),
            ),
            if (coverUrl.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: const Text('Remove cover photo'),
                subtitle: const Text('The Talaash banner will show instead'),
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice == 'remove') {
      store.setCoverUrl('');
      toast(context, 'Cover photo removed');
      return;
    }
    final file = await pickPhoto(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 82,
    );
    if (file == null || !context.mounted) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 5 * 1024 * 1024) {
      if (context.mounted) {
        toast(context, 'Choose a cover image smaller than 5 MB');
      }
      return;
    }
    try {
      final url = await store.uploadImage('profile', bytes, file.name);
      store.setCoverUrl(url);
      if (context.mounted) toast(context, 'Cover photo updated');
    } catch (e) {
      if (context.mounted) toast(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: coverUrl.isEmpty ? Pal.heroGradient : null,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        image: coverUrl.isEmpty
            ? null
            : DecorationImage(
                image: NetworkImage(coverUrl),
                fit: BoxFit.cover,
                onError: (_, _) {},
              ),
      ),
      child: Stack(
        children: [
          if (coverUrl.isEmpty) ...[
            Positioned(
              right: -30,
              top: -52,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Pal.tealBright.withValues(alpha: .35),
                    width: 18,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 30,
              bottom: 18,
              child: Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  gradient: Pal.goldGradient,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const Positioned(
              left: 22,
              top: 20,
              child: Text(
                'TALAASH',
                style: TextStyle(
                  color: Pal.tealBright,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.4,
                ),
              ),
            ),
          ],
          if (editable)
            Positioned(
              right: 14,
              top: 14,
              child: Material(
                color: Pal.plumDeep.withValues(alpha: .55),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Edit cover photo',
                  icon: const Icon(
                    Icons.edit_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                  onPressed: () => _changeCover(context),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Open to work" card. Own profile: toggle + edit options.
/// Other profile: shown only when the owner turned it on.
class OpenToCard extends StatelessWidget {
  const OpenToCard({
    super.key,
    required this.enabled,
    required this.options,
    required this.note,
    this.editable = false,
  });
  final bool enabled;
  final List<String> options;
  final String note;
  final bool editable;

  @override
  Widget build(BuildContext context) {
    if (!enabled && !editable) return const SizedBox.shrink();
    final store = TalaashScope.of(context);
    return TCard(
      color: Pal.lilac,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.work_outline_rounded, color: Pal.tealDeep),
              const SizedBox(width: 9),
              Expanded(child: tTitle('Open to work', size: 18)),
              if (editable)
                Switch(
                  value: enabled,
                  onChanged: (value) => store.setOpenTo(enabled: value),
                )
              else
                tag('OPEN TO WORK'),
            ],
          ),
          const SizedBox(height: 6),
          secondary(
            enabled
                ? (options.isEmpty
                      ? 'Open to new opportunities on Talaash.'
                      : 'Open to: ${options.join(' · ')}')
                : 'Turn this on so clients know you are available for work.',
          ),
          if (enabled && note.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            secondary(note.trim()),
          ],
          if (editable && enabled) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => showOpenToEditor(context),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edit what you are open to'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bottom sheet to pick Open-to options + a short note.
Future<void> showOpenToEditor(BuildContext context) async {
  final store = TalaashScope.of(context);
  var selected = {...store.openTo};
  final note = TextEditingController(text: store.openToNote);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            22,
            20,
            22,
            20 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tTitle('Open to', size: 20),
              const SizedBox(height: 6),
              secondary('Choose what you are looking for right now.'),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in openToOptions)
                    FilterChip(
                      label: Text(option),
                      selected: selected.contains(option),
                      onSelected: (on) => setState(() {
                        on ? selected.add(option) : selected.remove(option);
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: note,
                maxLength: 140,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'Available from June, remote preferred',
                ),
              ),
              const SizedBox(height: 8),
              TButton(
                'Save',
                icon: Icons.check_rounded,
                onTap: () {
                  store.setOpenTo(
                    enabled: true,
                    options: selected.toList(),
                    note: note.text,
                  );
                  Navigator.pop(ctx);
                  toast(context, 'Open to work updated');
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
  note.dispose();
}

/// Private dashboard (owner only): real profile views, post
/// impressions and search appearances. Numbers start at 0 and only
/// move when other people actually view / see / find the profile.
class ProfileDashboardCard extends StatelessWidget {
  const ProfileDashboardCard({super.key, required this.dashboard});
  final ProfileDashboard dashboard;

  Widget _stat(BuildContext context, int value, String label, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Pal.tealDeep, size: 20),
          const SizedBox(height: 6),
          Text(
            '$value',
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
              letterSpacing: -.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: context.mutedColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: tTitle('Your dashboard', size: 19)),
              const Icon(Icons.lock_outline_rounded, size: 16),
              const SizedBox(width: 5),
              Text(
                'Private to you',
                style: TextStyle(
                  fontSize: 12.5,
                  color: context.mutedColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _stat(
                context,
                dashboard.profileViews,
                'Profile views',
                Icons.visibility_outlined,
              ),
              _stat(
                context,
                dashboard.postImpressions,
                'Post impressions',
                Icons.dynamic_feed_outlined,
              ),
              _stat(
                context,
                dashboard.searchAppearances,
                'Search appearances',
                Icons.search_rounded,
              ),
            ],
          ),
          const SizedBox(height: 12),
          secondary(
            dashboard.hasAny
                ? 'Counted from real views, feed impressions and people '
                      'searches by other Talaash members.'
                : 'No activity yet. Share your profile link and post an '
                      'update — real views, impressions and search '
                      'appearances will count here.',
          ),
        ],
      ),
    );
  }
}

/// "Suggested for you" prompts for missing profile pieces.
class SuggestedPromptsCard extends StatelessWidget {
  const SuggestedPromptsCard({
    super.key,
    required this.prompts,
    required this.onAction,
  });
  final List<ProfilePrompt> prompts;
  final void Function(ProfilePrompt prompt) onAction;

  @override
  Widget build(BuildContext context) {
    if (prompts.isEmpty) return const SizedBox.shrink();
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          tTitle('Suggested for you', size: 19),
          const SizedBox(height: 4),
          secondary('Private to you — finish these to stand out.'),
          const SizedBox(height: 8),
          for (final prompt in prompts.take(3))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.lightbulb_outline_rounded,
                color: Pal.gold,
              ),
              title: Text(
                prompt.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(prompt.body),
              trailing: TextButton(
                onPressed: () => onAction(prompt),
                child: Text(prompt.actionLabel),
              ),
            ),
        ],
      ),
    );
  }
}

/// One LinkedIn-style entries section (Services / Experience /
/// Education / Licenses & certifications / Projects / Interests…).
class ProfileEntriesCard extends StatelessWidget {
  const ProfileEntriesCard({
    super.key,
    required this.title,
    required this.icon,
    required this.entries,
    this.emptyText,
    this.onEdit,
  });
  final String title;
  final IconData icon;
  final List<ProfileEntry> entries;

  /// Shown when empty (own profile). Null hides the card entirely
  /// when there is nothing real to show (other profiles).
  final String? emptyText;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty && emptyText == null) {
      return const SizedBox.shrink();
    }
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionHeader(title, onEdit == null ? null : 'Edit', onEdit),
          if (entries.isEmpty)
            secondary(emptyText!)
          else
            for (final entry in entries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(icon, color: Pal.tealDeep),
                title: Text(
                  entry.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: entry.subtitle.isEmpty ? null : Text(entry.subtitle),
              ),
        ],
      ),
    );
  }
}

/// Contact-info dialog honoring the owner's privacy choice.
/// [email]/[phone] are only passed in when the viewer may see
/// them; otherwise the dialog explains the restriction honestly.
Future<void> showContactInfo(
  BuildContext context, {
  required String name,
  required String publicUrl,
  String city = '',
  String? email,
  String? phone,
  required bool restricted,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('$name — contact info'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (publicUrl.isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.link_rounded, color: Pal.tealDeep),
              title: const Text('Profile link'),
              subtitle: Text(publicUrl),
              trailing: IconButton(
                tooltip: 'Copy link',
                icon: const Icon(Icons.copy_rounded, size: 19),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: publicUrl));
                  if (ctx.mounted) toast(ctx, 'Profile link copied');
                },
              ),
            ),
          if (city.trim().isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.location_on_outlined,
                color: Pal.tealDeep,
              ),
              title: const Text('Location'),
              subtitle: Text(city.trim()),
            ),
          if (email != null && email.isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.mail_outline_rounded,
                color: Pal.tealDeep,
              ),
              title: const Text('Email'),
              subtitle: Text(email),
            ),
          if (phone != null && phone.isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.phone_outlined, color: Pal.tealDeep),
              title: const Text('Phone'),
              subtitle: Text(phone),
            ),
          if (restricted)
            secondary(
              'Email and phone are shared with connections only. '
              'Connect first, or send a message on Talaash.',
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

/// "Add profile section" sheet: every section jumps to Edit
/// profile, where the fields live.
Future<void> showAddSectionSheet(BuildContext context) {
  const sections = <(String, IconData, String)>[
    ('About', Icons.person_outline_rounded, 'Tell your story'),
    ('Services', Icons.design_services_outlined, 'What clients can hire'),
    ('Experience', Icons.work_history_outlined, 'Roles and internships'),
    ('Education', Icons.school_outlined, 'Degree and university'),
    (
      'Licenses & certifications',
      Icons.workspace_premium_outlined,
      'Courses you completed',
    ),
    ('Projects', Icons.folder_special_outlined, 'Work you have built'),
    ('Skills', Icons.bolt_outlined, 'Tools and strengths'),
    ('Interests', Icons.interests_outlined, 'Topics and communities'),
  ];
  return showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(22, 20, 22, 6),
              child: Text(
                'Add profile section',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
            ),
            for (final (title, icon, subtitle) in sections)
              ListTile(
                leading: Icon(icon, color: Pal.tealDeep),
                title: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(subtitle),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  Nav.go(context, 'edit_profile');
                },
              ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    ),
  );
}

/// Share sheet: QR code (public URL only), copy link, WhatsApp.
Future<void> shareProfileSheet(
  BuildContext context,
  String url, {
  String name = '',
}) async {
  if (url.isEmpty) {
    toast(context, 'Set a username first to get your public link');
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Share profile',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                'https://api.qrserver.com/v1/create-qr-code/?size=220x220&margin=8&data=${Uri.encodeComponent(url)}',
                width: 220,
                height: 220,
                errorBuilder: (_, __, ___) => const SizedBox(
                  width: 220,
                  height: 220,
                  child: Center(child: Icon(Icons.qr_code_2, size: 80)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text('Scan to open this profile'),
            const SizedBox(height: 12),
            SelectableText(url, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => copyProfileLink(ctx, url),
              icon: const Icon(Icons.link_rounded),
              label: const Text('Copy link'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => launchUrl(
                Uri.parse(
                  'https://wa.me/?text=${Uri.encodeComponent('${name.isEmpty ? 'My profile' : name} on Talaash: $url')}',
                ),
              ),
              icon: const Icon(Icons.chat_outlined),
              label: const Text('Share on WhatsApp'),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Copies the public profile link and confirms it.
Future<void> copyProfileLink(BuildContext context, String url) async {
  if (url.isEmpty) {
    toast(context, 'Set a username first to get your public link');
    return;
  }
  await Clipboard.setData(ClipboardData(text: url));
  if (context.mounted) toast(context, 'Profile link copied');
}

/// "Save profile as PDF": builds a real PDF CV from the profile
/// fields and opens the platform save dialog. Falls back to
/// copying the CV text when saving is unavailable/cancelled.
Future<void> saveProfilePdf(
  BuildContext context, {
  required String name,
  required String cvText,
}) async {
  final bytes = profileCvPdf(cvText);
  final safeName = name
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  try {
    final path = await FilePicker.platform.saveFile(
      dialogTitle: 'Save profile as PDF',
      fileName: '${safeName.isEmpty ? 'talaash-profile' : safeName}-cv.pdf',
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      bytes: bytes,
    );
    if (!context.mounted) return;
    if (path != null) {
      toast(context, 'Profile PDF saved');
      return;
    }
  } catch (_) {
    // Save dialog unavailable on this platform: copy fallback below.
  }
  await Clipboard.setData(ClipboardData(text: cvText));
  if (context.mounted) {
    toast(context, 'CV text copied — paste it anywhere to share');
  }
}

/// About section with see-more expansion and an edit pencil.
class AboutCard extends StatefulWidget {
  const AboutCard({super.key, required this.about, this.onEdit});
  final String about;
  final VoidCallback? onEdit;
  @override
  State<AboutCard> createState() => _AboutCardState();
}

class _AboutCardState extends State<AboutCard> {
  bool _expanded = false;
  @override
  Widget build(BuildContext context) {
    final text = widget.about.trim();
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: tTitle('About', size: 19)),
              if (widget.onEdit != null)
                IconButton(
                  tooltip: 'Edit about',
                  onPressed: widget.onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 19),
                ),
            ],
          ),
          const SizedBox(height: 6),
          secondary(
            text.isEmpty
                ? 'Tell clients who you are, what you build and what you are looking for.'
                : text,
          ),
          if (text.length > 280)
            TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(_expanded ? 'See less' : 'See more'),
            ),
          if (_expanded && text.length > 280) secondary(text),
        ],
      ),
    );
  }
}

/// Featured section. Entries reuse ProfileEntry: title = display
/// title, detail = URL or post docId, year = kind
/// (post/article/link/media). Own profile can add/remove.
class FeaturedCard extends StatelessWidget {
  const FeaturedCard({super.key, required this.entries, this.editable = false});
  final List<ProfileEntry> entries;
  final bool editable;

  IconData _icon(String kind) => switch (kind) {
    'article' => Icons.article_outlined,
    'link' => Icons.link_rounded,
    'media' => Icons.photo_outlined,
    _ => Icons.dynamic_feed_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    if (entries.isEmpty && !editable) return const SizedBox.shrink();
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: tTitle('Featured', size: 19)),
              if (editable)
                IconButton(
                  tooltip: 'Add featured',
                  onPressed: () => showAddFeaturedSheet(context),
                  icon: const Icon(Icons.add_rounded),
                ),
            ],
          ),
          if (entries.isEmpty)
            secondary(
              'Showcase your best work — add a post, article, link or photo.',
            ),
          for (final e in entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: e.year == 'media' && e.detail.startsWith('http')
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        e.detail,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            Icon(_icon(e.year), size: 28),
                      ),
                    )
                  : Icon(_icon(e.year), color: Pal.tealDeep),
              title: Text(
                e.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                e.year == 'post' || e.year == 'article'
                    ? 'Post on Talaash'
                    : e.detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: editable
                  ? IconButton(
                      tooltip: 'Remove',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => s.setFeatured([
                        for (final x in s.featured)
                          if (x != e) x,
                      ]),
                    )
                  : const Icon(Icons.chevron_right_rounded),
              onTap: () {
                if (e.year == 'post' || e.year == 'article') {
                  final post = s.posts
                      .where((p) => p.docId == e.detail)
                      .firstOrNull;
                  if (post != null) {
                    s.activePostId = post.id;
                    Nav.go(context, 'post_details');
                  } else {
                    toast(context, 'That post is no longer available');
                  }
                } else if (e.detail.startsWith('http')) {
                  Clipboard.setData(ClipboardData(text: e.detail));
                  toast(context, 'Link copied');
                }
              },
            ),
        ],
      ),
    );
  }
}

/// Add-to-Featured sheet: my post/article, a link, or media upload.
void showAddFeaturedSheet(BuildContext context) {
  final s = TalaashScope.of(context);
  final titleController = TextEditingController();
  final urlController = TextEditingController();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(sheet).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Add featured',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.dynamic_feed_outlined),
            title: const Text('Add a post or article'),
            subtitle: Text(
              s.posts.where(s.isOwnPost).isEmpty
                  ? 'You have no posts yet'
                  : 'Pick from your posts',
            ),
            onTap: s.posts.where(s.isOwnPost).isEmpty
                ? null
                : () {
                    Navigator.pop(sheet);
                    _pickFeaturedPost(context);
                  },
          ),
          const Divider(),
          TextField(
            controller: titleController,
            decoration: const InputDecoration(
              labelText: 'Link title',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: urlController,
            decoration: const InputDecoration(
              labelText: 'Link URL (https://…)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final file = await pickPhoto(
                      source: ImageSource.gallery,
                      maxWidth: 1400,
                      imageQuality: 82,
                    );
                    if (file == null) return;
                    final bytes = await file.readAsBytes();
                    try {
                      final url = await s.uploadImage(
                        'profile',
                        bytes,
                        file.name,
                      );
                      s.setFeatured([
                        ...s.featured,
                        ProfileEntry(
                          title: titleController.text.trim().isEmpty
                              ? 'Featured photo'
                              : titleController.text.trim(),
                          detail: url,
                          year: 'media',
                        ),
                      ]);
                      if (sheet.mounted) Navigator.pop(sheet);
                    } catch (e) {
                      if (context.mounted) toast(context, '$e');
                    }
                  },
                  icon: const Icon(Icons.photo_outlined),
                  label: const Text('Add media'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    final url = urlController.text.trim();
                    if (!url.startsWith('http')) {
                      toast(context, 'Enter a valid https link');
                      return;
                    }
                    s.setFeatured([
                      ...s.featured,
                      ProfileEntry(
                        title: titleController.text.trim().isEmpty
                            ? url
                            : titleController.text.trim(),
                        detail: url,
                        year: 'link',
                      ),
                    ]);
                    Navigator.pop(sheet);
                  },
                  child: const Text('Add link'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

void _pickFeaturedPost(BuildContext context) {
  final s = TalaashScope.of(context);
  final mine = s.posts.where(s.isOwnPost).toList();
  showModalBottomSheet<void>(
    context: context,
    builder: (sheet) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          const ListTile(
            title: Text(
              'Choose a post',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          for (final p in mine.take(20))
            ListTile(
              leading: Icon(
                p.kind == 'Article'
                    ? Icons.article_outlined
                    : Icons.dynamic_feed_outlined,
              ),
              title: Text(p.text, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text(p.kind),
              onTap: () {
                if (p.docId == null) {
                  toast(context, 'This post is still publishing');
                  return;
                }
                s.setFeatured([
                  ...s.featured,
                  ProfileEntry(
                    title: p.text.length > 80
                        ? '${p.text.substring(0, 80)}…'
                        : p.text,
                    detail: p.docId!,
                    year: p.kind == 'Article' ? 'article' : 'post',
                  ),
                ]);
                Navigator.pop(sheet);
                toast(context, 'Added to Featured');
              },
            ),
        ],
      ),
    ),
  );
}

/// Analytics detail: real profile views, per-post impressions and
/// search appearances. Who-viewed names come from the real
/// profile_view notifications (retention), never invented.
void showAnalyticsDetail(BuildContext context) {
  final s = TalaashScope.of(context);
  final d = s.myDashboard;
  final myPosts = s.posts.where(s.isOwnPost).toList()
    ..sort((a, b) => b.impressions.compareTo(a.impressions));
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Analytics',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
          ),
          const SizedBox(height: 4),
          secondary('Private to you. Real counts only.'),
          const SizedBox(height: 14),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.visibility_outlined),
            title: Text('${d.profileViews} profile views'),
            subtitle: const Text('People who opened your profile'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () {
              Navigator.pop(sheet);
              Nav.go(context, 'retention');
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.search_rounded),
            title: Text('${d.searchAppearances} search appearances'),
            subtitle: const Text('Times you appeared in people search'),
          ),
          const Divider(),
          const Text(
            'Post impressions',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          if (myPosts.isEmpty)
            secondary('Your posts and their impressions will appear here.')
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final p in myPosts.take(10))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        p.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${p.impressions} impressions · ${p.likes} likes · ${p.comments.length} comments',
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

/// Activity: followers count + see-all, my posts, my comments.
class ActivityCard extends StatelessWidget {
  const ActivityCard({super.key, required this.member});
  final TMember? member; // null = me

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final isMe = member == null;
    final followers = isMe ? s.myFollowers : member!.followers;
    final posts = isMe
        ? s.posts.where(s.isOwnPost).toList()
        : s.posts.where((p) => p.ownerId == member!.uid).toList();
    final myComments = isMe
        ? [
            for (final p in s.posts)
              for (final c in p.commentDetails)
                if (c.authorId == s.uid) (post: p, comment: c),
          ]
        : const [];
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: tTitle('Activity', size: 19)),
              TextButton(
                onPressed: () => Nav.go(context, 'explore_feed'),
                child: const Text('See feed'),
              ),
            ],
          ),
          secondary('$followers followers'),
          const SizedBox(height: 10),
          if (posts.isEmpty && myComments.isEmpty)
            secondary(
              isMe
                  ? 'Your posts and comments will appear here.'
                  : 'No posts yet.',
            ),
          for (final p in posts.take(3)) postTile(context, p),
          if (myComments.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'Comments',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            for (final entry in myComments.take(5))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.mode_comment_outlined, size: 19),
                title: Text(entry.comment.text, maxLines: 2),
                subtitle: Text(
                  'On ${entry.post.author}\'s post',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () {
                  s.activePostId = entry.post.id;
                  Nav.go(context, 'post_details');
                },
              ),
          ],
        ],
      ),
    );
  }
}

/// Recommendations: real endorsements + ask a connection.
class RecommendationsCard extends StatelessWidget {
  const RecommendationsCard({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          tTitle('Recommendations', size: 19),
          const SizedBox(height: 6),
          if (s.myApprovedEndorsements.isEmpty)
            secondary(
              'No recommendations yet. Ask a connection or teacher to endorse your skills.',
            )
          else
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final e in s.myApprovedEndorsements)
                  tag('${e.skill} · ${e.endorserName}'),
              ],
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 9,
            children: [
              OutlinedButton.icon(
                onPressed: () => showAskRecommendationSheet(context),
                icon: const Icon(Icons.rate_review_outlined, size: 17),
                label: const Text('Ask for a recommendation'),
              ),
              TextButton(
                onPressed: () => Nav.go(context, 'endorsements'),
                child: const Text('Skill endorsements'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

void showAskRecommendationSheet(BuildContext context) {
  final s = TalaashScope.of(context);
  final connections = s.members
      .where((m) => m.connected && !m.blocked)
      .toList();
  final message = TextEditingController();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(sheet).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ask for a recommendation',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: message,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Message (optional)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          if (connections.isEmpty)
            secondary(
              'Connect with people first — recommendations come from your connections.',
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final m in connections)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: avatar(m.name, radius: 18, photoUrl: m.photoUrl),
                      title: Text(m.name),
                      subtitle: Text(
                        m.headline.isEmpty ? m.university : m.headline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.send_rounded),
                      onTap: () {
                        s.askRecommendation(m, message.text);
                        Navigator.pop(sheet);
                        toast(context, 'Request sent to ${m.name}');
                      },
                    ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

/// Edit Intro sheet: name, headline, city, university, username,
/// contact privacy + phone — the LinkedIn intro fields.
void showEditIntroSheet(BuildContext context) {
  final s = TalaashScope.of(context);
  final name = TextEditingController(text: s.name);
  final headline = TextEditingController(text: s.headline);
  final city = TextEditingController(text: s.city);
  final university = TextEditingController(text: s.university);
  final username = TextEditingController(text: s.username);
  final phone = TextEditingController(text: s.phone);
  var privacy = s.contactPrivacy;
  var showPhone = s.showPhone;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => StatefulBuilder(
      builder: (sheet, setSheetState) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(sheet).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Edit intro',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: name,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: headline,
                decoration: const InputDecoration(
                  labelText: 'Headline',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: city,
                decoration: const InputDecoration(
                  labelText: 'City',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              PakistanUniversityField(
                controller: university,
                label: 'University / institute',
              ),
              TextField(
                controller: username,
                decoration: const InputDecoration(
                  labelText: 'Username (public URL)',
                  helperText: 'talaash.microx.tech/in/username',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: privacy,
                decoration: const InputDecoration(
                  labelText: 'Who can see your contact info',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: const [
                  DropdownMenuItem(value: 'everyone', child: Text('Everyone')),
                  DropdownMenuItem(
                    value: 'connections',
                    child: Text('Connections only'),
                  ),
                  DropdownMenuItem(value: 'only_me', child: Text('Only me')),
                ],
                onChanged: (v) => setSheetState(() => privacy = v ?? privacy),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone (optional)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show phone in contact info'),
                value: showPhone,
                onChanged: (v) => setSheetState(() => showPhone = v),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () async {
                  final error = usernameError(username.text);
                  if (error != null) {
                    toast(context, error);
                    return;
                  }
                  final claimError = await s.claimUsername(username.text);
                  if (claimError != null) {
                    if (context.mounted) toast(context, claimError);
                    return;
                  }
                  s.editProfile(
                    name.text.trim(),
                    s.about,
                    s.skills,
                    s.semester,
                    nextUniversity: university.text.trim(),
                    nextCity: city.text.trim(),
                    nextHeadline: headline.text.trim(),
                    nextContactPrivacy: privacy,
                    nextPhone: phone.text.trim(),
                    nextShowPhone: showPhone,
                  );
                  if (sheet.mounted) Navigator.pop(sheet);
                  if (context.mounted) toast(context, 'Intro saved');
                },
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Full-screen photo viewer with an edit action on my own photo.
void showPhotoViewer(
  BuildContext context, {
  required String name,
  required String photoUrl,
  bool editable = false,
}) {
  showDialog<void>(
    context: context,
    builder: (dialog) => Dialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (photoUrl.isNotEmpty)
            Image.network(
              photoUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => avatar(name, radius: 70),
            )
          else
            Padding(
              padding: const EdgeInsets.all(28),
              child: avatar(name, radius: 70),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                if (editable)
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(dialog);
                      Nav.go(context, 'edit_profile');
                    },
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit photo'),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// People also viewed / similar profiles with Connect + Message.
class PeopleAlsoViewedCard extends StatelessWidget {
  const PeopleAlsoViewedCard({
    super.key,
    required this.people,
    this.title = 'People also viewed',
  });
  final List<TMember> people;
  final String title;

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    if (people.isEmpty) return const SizedBox.shrink();
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          tTitle(title, size: 18),
          const SizedBox(height: 8),
          for (final m in people.take(5))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: avatar(m.name, radius: 20, photoUrl: m.photoUrl),
              title: Text(
                m.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                m.headline.isEmpty
                    ? (m.university.isEmpty ? m.skill : m.university)
                    : m.headline,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: () => s.toggleConnection(m),
                    child: Text(switch (m.connectionState) {
                      'connected' => 'Connected',
                      'pending_sent' => 'Pending',
                      'pending_received' => 'Accept',
                      _ => 'Connect',
                    }),
                  ),
                  IconButton(
                    tooltip: 'Message',
                    onPressed: () async {
                      final opened = await s.startChatWith(m);
                      if (!context.mounted) return;
                      if (opened) {
                        Nav.go(context, 'chat_conversation');
                      } else {
                        toast(
                          context,
                          s.lastWriteError ??
                              'Could not open this conversation.',
                        );
                      }
                    },
                    icon: const Icon(Icons.chat_bubble_outline_rounded),
                  ),
                ],
              ),
              onTap: () {
                s.activeMemberId = m.id;
                Nav.go(context, 'talent_profile');
              },
            ),
        ],
      ),
    );
  }
}
