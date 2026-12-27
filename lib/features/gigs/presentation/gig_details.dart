import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class GigDetailsPage extends StatefulWidget {
  const GigDetailsPage({super.key});
  @override
  State<GigDetailsPage> createState() => _GigDetailsPageState();
}

class _GigDetailsPageState extends State<GigDetailsPage> {
  String _selectedPackage = 'Standard';
  bool _viewRecorded = false;

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final g = s.gig(s.activeGigId);
    if (g == null) return const TPage(title: 'Gig unavailable', children: []);
    if (!_viewRecorded) {
      _viewRecorded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => s.recordGigView(g));
    }
    final owner = s.members.where((m) => m.uid == g.ownerId).firstOrNull;
    return TPage(
      title: g.title,
      subtitle: 'Offered by ${g.owner}',
      tag: 'SERVICES / DETAILS',
      children: [
        TCard(
          color: Pal.lilac,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  tag(g.category),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      [
                        if (g.views > 0) '${g.views} views',
                        if (g.applicationsCount > 0)
                          '${g.applicationsCount} applications',
                      ].join(' · '),
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 13, color: Pal.muted),
                    ),
                  ),
                ],
              ),
              space,
              tTitle('Starting at PKR ${g.price}', size: 28),
              space,
              secondary(g.description),
              if (owner != null) ...[
                const SizedBox(height: 12),
                secondary(
                  '${owner.name} · ${owner.sellerLevel.label}${owner.completedOrders > 0 ? ' · ${owner.completedOrders} completed orders' : ''}${owner.verified ? ' · Verified' : ''}${owner.premium ? ' · Premium' : ''}',
                ),
              ],
            ],
          ),
        ),
        sectionHeader('Choose a package'),
        for (final pkg in g.packages)
          InkWell(
            onTap: () => setState(() => _selectedPackage = pkg.name),
            borderRadius: BorderRadius.circular(26),
            child: TCard(
              color: _selectedPackage == pkg.name ? Pal.lilac : Pal.card,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _selectedPackage == pkg.name
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: Pal.purple,
                      ),
                      const SizedBox(width: 9),
                      Expanded(child: tTitle(pkg.name, size: 18)),
                      tTitle('PKR ${pkg.price}', size: 18),
                    ],
                  ),
                  const SizedBox(height: 8),
                  secondary(
                    '${pkg.deliveryDays} days delivery · ${pkg.revisions} revision${pkg.revisions == 1 ? '' : 's'}',
                  ),
                  const SizedBox(height: 10),
                  for (final f in pkg.features)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: Pal.olive,
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Text(f)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tTitle('What is included?'),
              space,
              secondary(
                'Consultation, milestone planning and deliverable handoff. Payment stays in escrow until you release it.',
              ),
              space,
              if (g.ownerId == s.uid)
                secondary(
                  'This is your gig. Buyers apply here; manage it from My Gigs.',
                )
              else if (s.hasAppliedToGig(g))
                secondary(
                  'You already applied to this gig. Track it in My Applications.',
                )
              else
                TButton(
                  'Apply with $_selectedPackage package',
                  onTap: () {
                    s.applyProjectMode = false;
                    s.selectedGigPackage = _selectedPackage;
                    Nav.go(context, 'apply_to_gig');
                  },
                ),
            ],
          ),
        ),
        if (g.ownerId == s.uid)
          TButton(
            'Manage in My Gigs',
            outline: true,
            icon: Icons.edit_outlined,
            onTap: () => Nav.go(context, 'my_gigs'),
          ),
      ],
    );
  }
}
