import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../shared/models/app_entities.dart';
import '../../../shared/widgets/pieces.dart';
import '../../media/data/student_card_storage.dart';

/// Admin-only student-card viewer.
///
/// New cards are private Firebase Storage objects: the bytes are
/// loaded through the authenticated Storage SDK (storage.rules
/// allows owner + admin), so no download URL is ever created or
/// shown. Cards uploaded before private storage still carry a
/// public Cloudinary URL; those are shown but clearly marked
/// legacy so an admin knows the link is public until the student
/// re-uploads.
class StudentCardImage extends StatelessWidget {
  const StudentCardImage({super.key, required this.member, this.height = 220});

  final TMember member;
  final double height;

  static final _cards = StudentCardStorage();

  @override
  Widget build(BuildContext context) {
    final path = member.studentCardPath.trim();
    if (path.isNotEmpty) {
      return FutureBuilder<Uint8List?>(
        future: _cards.loadBytes(path),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return SizedBox(
              height: height,
              child: const Center(child: CircularProgressIndicator()),
            );
          }
          final bytes = snap.data;
          if (snap.hasError || bytes == null || bytes.isEmpty) {
            return secondary(
              'Card image could not load. Check that storage.rules '
              'is published and this account is an admin.',
            );
          }
          return ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(
              bytes,
              height: height,
              width: double.infinity,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  secondary('Card image could not load.'),
            ),
          );
        },
      );
    }
    final legacyUrl = member.studentCardUrl.trim();
    if (legacyUrl.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          tag('Legacy public link — ask student to re-upload'),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.network(
              legacyUrl,
              height: height,
              width: double.infinity,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  secondary('Card image could not load.'),
            ),
          ),
        ],
      );
    }
    return secondary('No card image uploaded yet.');
  }
}
