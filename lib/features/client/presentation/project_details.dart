import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class ProjectDetailsPage extends StatelessWidget {
  const ProjectDetailsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final p = s.project(s.activeProjectId);
    if (p == null) {
      return const TPage(
        title: 'Project unavailable',
        children: [
          TCard(
            child: Text(
              'This project could not be found. It may have been removed.',
            ),
          ),
        ],
      );
    }
    final isOwner = p.ownerId != null && p.ownerId == s.uid;
    return TPage(
      title: p.title,
      subtitle: p.client,
      tag: 'CLIENT / PROJECT DETAILS',
      children: [
        TCard(
          color: Pal.lilac,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tag(p.category),
              space,
              tTitle('PKR ${p.budget}', size: 27),
              space,
              secondary(p.description),
              space,
              tag(p.status),
              if (p.ownerId != null && p.ownerId != s.uid) ...[
                const SizedBox(height: 12),
                TButton(
                  'View company page',
                  outline: true,
                  icon: Icons.business_outlined,
                  onTap: () {
                    final company = s.members
                        .where((m) => m.uid == p.ownerId)
                        .firstOrNull;
                    if (company != null) {
                      s.activeMemberId = company.id;
                      Nav.go(context, 'company_page');
                    } else {
                      Nav.go(context, 'companies');
                    }
                  },
                ),
              ],
            ],
          ),
        ),
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tTitle('Scope & expectations'),
              space,
              secondary(
                'One tap sends your profile as your CV — university, degree, semester, CGPA, skills, projects and internships.',
              ),
              space,
              if (isOwner)
                secondary(
                  'This is your project. Applications arrive in Applications Received.',
                )
              else if (s.hasAppliedToProject(p))
                secondary(
                  'You already applied to this project. Track it in My Applications.',
                )
              else
                TButton(
                  'Apply with my profile CV',
                  onTap: () {
                    s.applyProjectMode = true;
                    Nav.go(context, 'apply_to_gig');
                  },
                  icon: Icons.send_outlined,
                ),
            ],
          ),
        ),
        if (isOwner) ...[
          TButton(
            'View applicants',
            icon: Icons.assignment_outlined,
            onTap: () => Nav.go(context, 'applications_received'),
          ),
          space,
          TButton(
            'Edit project',
            outline: true,
            icon: Icons.edit_outlined,
            onTap: () => Nav.go(context, 'edit_project'),
          ),
        ],
      ],
    );
  }
}
