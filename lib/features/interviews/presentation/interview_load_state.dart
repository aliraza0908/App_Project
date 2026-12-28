import 'package:flutter/material.dart';

import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class InterviewLoadError extends StatelessWidget {
  const InterviewLoadError({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => TCard(
    child: Column(
      children: [
        const Icon(Icons.cloud_off_outlined, size: 32),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        TButton('Retry', icon: Icons.refresh, onTap: onRetry),
      ],
    ),
  );
}

class InterviewListLoading extends StatelessWidget {
  const InterviewListLoading({super.key});

  @override
  Widget build(BuildContext context) => const SkeletonList(count: 2);
}
