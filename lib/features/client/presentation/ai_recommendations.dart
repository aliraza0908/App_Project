import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/member_directory.dart';
import '../../../data/store.dart';
import '../../../data/matching.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/media.dart';
import '../../../shared/widgets/states.dart';

class AiRecommendationsPage extends StatefulWidget {
  const AiRecommendationsPage({super.key});
  @override
  State<AiRecommendationsPage> createState() => _AiRecommendationsPageState();
}

class _AiRecommendationsPageState extends State<AiRecommendationsPage> {
  int? selectedId;
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    // Only MY projects can drive recommendations — never someone
    // else's brief.
    final mine = s.projects.where((p) => p.ownerId == s.uid).toList();
    if (mine.isEmpty) {
      return TPage(
        title: 'Talent matching',
        subtitle: 'Create a project first to see suggested talent.',
        tag: 'CLIENT / EXPLAINABLE MATCH',
        children: [
          EmptyState(
            icon: Icons.auto_awesome,
            title: 'No projects of yours yet',
            message:
                'Post a project brief and Talaash will suggest students whose skills and rate fit it.',
            ctaLabel: 'Post a project',
            onCta: () => Nav.go(context, 'post_project'),
          ),
        ],
      );
    }
    final project =
        mine
            .where((p) => p.id == (selectedId ?? s.activeProjectId))
            .firstOrNull ??
        mine.first;
    return TPage(
      title: 'Smart talent matches',
      subtitle: 'Find relevant students for your project requirements.',
      tag: 'CLIENT / EXPLAINABLE MATCH',
      children: [
        TCard(
          color: Pal.lilac,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome, color: Pal.purple),
                  const SizedBox(width: 10),
                  Expanded(child: tTitle('Local recommendations', size: 18)),
                ],
              ),
              space,
              secondary(
                'These are transparent rule-based previews, NOT actual AI predictions. Matching uses skills, the project budget and semester only.',
              ),
            ],
          ),
        ),
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose project brief',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              DropdownButton<int>(
                value: project.id,
                isExpanded: true,
                items: [
                  for (final p in mine)
                    DropdownMenuItem(
                      value: p.id,
                      child: Text(p.title, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (id) => setState(() => selectedId = id),
              ),
              secondary(
                'Category: ${project.category} • Budget: PKR ${project.budget}',
              ),
            ],
          ),
        ),
        StreamBuilder<Map<String, Map<String, dynamic>>>(
          stream: MemberDirectory.watchProfiles(),
          builder: (context, snap) {
            final docs = snap.data ?? const {};
            final candidates = s.members.where((m) {
              if (m.blocked) return false;
              if (m.role.isNotEmpty && m.role != 'student') return false;
              if (!m.discoverable) return false;
              return isDiscoverableStudent(docs[m.uid]);
            }).toList();
            // Top-10 via bounded heap selection, not a full sort.
            final matches = recommendTalent(project, candidates, limit: 10);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                sectionHeader('Top ${matches.length} suggested profiles'),
                if (matches.isEmpty)
                  EmptyState(
                    icon: Icons.person_search_outlined,
                    title: 'No students to suggest yet',
                    message:
                        'When discoverable students join Talaash, matches for this brief will appear here.',
                    ctaLabel: 'Search talent',
                    onCta: () => Nav.go(context, 'talent_search'),
                  ),
                for (final result in matches)
                  TCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Portrait(
                              result.member.name,
                              radius: 25,
                              photoUrl: result.member.photoUrl,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  tTitle(result.member.name, size: 17),
                                  secondary(result.member.skill),
                                ],
                              ),
                            ),
                            Text(
                              '${result.score}%',
                              style: const TextStyle(
                                color: Pal.purple,
                                fontWeight: FontWeight.w800,
                                fontSize: 19,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 11),
                        LinearProgressIndicator(
                          value: result.score / 100,
                          color: Pal.olive,
                          backgroundColor: Pal.line,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        const SizedBox(height: 11),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final reason in result.explanations)
                              tag(reason),
                          ],
                        ),
                        const SizedBox(height: 13),
                        Row(
                          children: [
                            Expanded(
                              child: secondary(
                                result.member.rate > 0
                                    ? 'From PKR ${result.member.rate}'
                                    : 'Rate not set',
                              ),
                            ),
                            TButton(
                              'View profile',
                              onTap: () {
                                s.activeMemberId = result.member.id;
                                Nav.go(context, 'talent_profile');
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        TButton(
          'Open my shortlist',
          outline: true,
          onTap: () => Nav.go(context, 'shortlisted_talent'),
        ),
      ],
    );
  }
}
