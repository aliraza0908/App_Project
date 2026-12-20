import 'package:flutter/material.dart';
import '../../../data/platform_config.dart';
import '../../../shared/widgets/editors.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class PostProjectPage extends StatelessWidget {
  const PostProjectPage({super.key});
  @override
  Widget build(BuildContext context) {
    // Hiring switch (config/platform) genuinely gates new briefs.
    return StreamBuilder<Map<String, bool>>(
      stream: PlatformConfig.watch(),
      builder: (context, snap) {
        if (snap.data?['hiringEnabled'] == false) {
          return const TPage(
            title: 'Post Project',
            subtitle: 'Hiring is paused right now.',
            tag: 'CLIENT / PROJECTS',
            children: [
              EmptyState(
                icon: Icons.work_off_outlined,
                title: 'Hiring workflow is paused',
                message:
                    'The Talaash team has temporarily paused new project posting. Please check back soon.',
              ),
            ],
          );
        }
        return const EntryEditor(mode: 'post_project');
      },
    );
  }
}
