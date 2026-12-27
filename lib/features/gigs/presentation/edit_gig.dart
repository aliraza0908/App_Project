import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../domain/entities/gig.dart';
import '../../../shared/widgets/pieces.dart';
import 'gig_form.dart';

/// Receives the Gig to edit as a route argument, so the form is prefilled.
class EditGigPage extends StatelessWidget {
  const EditGigPage({super.key});
  @override
  Widget build(BuildContext context) {
    final gig = ModalRoute.of(context)?.settings.arguments;
    if (gig is Gig) return GigFormScreen(initial: gig);
    return TPage(
      title: 'Edit gig',
      tag: 'STUDENT / MY GIGS',
      children: [
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              secondary('Choose a gig from My Gigs to edit it.'),
              space,
              TButton(
                'Go to My Gigs',
                icon: Icons.list_alt,
                onTap: () => Nav.go(context, 'my_gigs'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
