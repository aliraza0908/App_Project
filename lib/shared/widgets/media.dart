import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/theme.dart';

/// Cover + avatar rendering with honest placeholders.
///
/// A cover shows ONLY the real uploaded image. When there is none (or
/// it fails to load) a clean navy/teal gradient placeholder with the
/// category name shows instead — never stock photography that could
/// be mistaken for the user's own work. Avatars fall back to initials
/// on any load error.
class TalaashMedia {
  static IconData categoryIcon(String category) => switch (category) {
    'Design' => Icons.palette_outlined,
    'AI & Data' => Icons.psychology_outlined,
    'Writing' => Icons.edit_note_outlined,
    'Marketing' => Icons.campaign_outlined,
    _ => Icons.code_rounded,
  };
}

class NetworkCover extends StatelessWidget {
  const NetworkCover({
    super.key,
    this.category = 'Development',
    this.height = 150,
    this.radius = 18,
    this.imageUrl,
  });
  final String category;
  final String? imageUrl;
  final double height, radius;

  Widget _placeholder() => Container(
    width: double.infinity,
    height: height,
    decoration: const BoxDecoration(gradient: Pal.heroGradient),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          TalaashMedia.categoryIcon(category),
          size: 34,
          color: Pal.tealBright,
        ),
        const SizedBox(height: 8),
        Text(
          category.toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'No cover image yet',
          style: TextStyle(color: Color(0xFFC5BFCA), fontSize: 11.5),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim() ?? '';
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: url.isEmpty
            ? _placeholder()
            : Image(
                image: CachedNetworkImageProvider(url),
                fit: BoxFit.cover,
                loadingBuilder: (ctx, child, progress) =>
                    progress == null ? child : _placeholder(),
                errorBuilder: (ctx, error, stack) => _placeholder(),
              ),
      ),
    );
  }
}

class Portrait extends StatelessWidget {
  const Portrait(this.name, {super.key, this.radius = 22, this.photoUrl});
  final String name;
  final double radius;
  final String? photoUrl;

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Widget _fallback() => CircleAvatar(
    radius: radius,
    backgroundColor: Pal.lilac,
    child: Text(
      _initials,
      style: TextStyle(
        color: Pal.purple,
        fontWeight: FontWeight.w800,
        fontSize: radius * .72,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.trim() ?? '';
    if (url.isEmpty) return _fallback();
    return ClipOval(
      child: Image(
        image: CachedNetworkImageProvider(url),
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        loadingBuilder: (ctx, child, progress) =>
            progress == null ? child : _fallback(),
        errorBuilder: (ctx, error, stack) => _fallback(),
      ),
    );
  }
}

class SelectedMediaPreview extends StatelessWidget {
  const SelectedMediaPreview({
    super.key,
    this.bytes,
    this.name,
    this.video = false,
  });
  final Uint8List? bytes;
  final String? name;
  final bool video;
  @override
  Widget build(BuildContext context) {
    if (name == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Pal.lilac,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (bytes != null && !video)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                bytes!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          if (video)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Icon(
                  Icons.play_circle_outline,
                  color: Pal.purple,
                  size: 56,
                ),
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                video ? Icons.movie_outlined : Icons.image_outlined,
                color: Pal.purple,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
