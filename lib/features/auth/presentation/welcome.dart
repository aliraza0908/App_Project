import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../shared/widgets/pieces.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});
  @override
  Widget build(BuildContext context) {
    return TPage(
      title: 'Your talent deserves a real beginning.',
      subtitle:
          'Meet your people, share your work and turn what you know into what comes next. A professional home for Pakistan\'s students and fresh graduates.',
      tag: 'WELCOME TO TALAASH',
      nav: false,
      children: [
        TCard(
          color: Pal.lilac,
          child: Column(
            children: [
              const Icon(Icons.school_outlined, size: 54, color: Pal.purple),
              space,
              tTitle('Students. Clients. Real opportunities.'),
              space,
              secondary(
                'Build a portfolio, hire young talent and collaborate on impactful projects.',
              ),
            ],
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: TButton(
            'Choose your role',
            onTap: () => Nav.go(context, 'role_selection'),
          ),
        ),
        TextButton(
          onPressed: () => Nav.go(context, 'sign_in'),
          child: const Text('Already have an account? Sign in'),
        ),
        space,
        const TeamSection(),
      ],
    );
  }
}
