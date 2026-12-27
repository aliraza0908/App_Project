import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/router.dart';
import '../../../data/app_scope.dart';
import '../domain/verification_logic.dart';

class VerificationPage extends StatelessWidget {
  const VerificationPage({super.key});
  @override
  Widget build(BuildContext context) {
    final store = TalaashScope.of(context);
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final steps = verificationSteps(
          role: store.role,
          emailVerified:
              FirebaseAuth.instance.currentUser?.emailVerified ?? false,
          studentVerified: store.myVerified,
          studentStatus: store.myVerificationStatus,
          rejectionReason: store.verificationRejectionReason,
          rollNumber: store.rollNumber,
          companyStatus: store.myCompanyStatus,
          companyRejectionReason: store.myCompanyRejectionReason,
          profilePercent: store.profileCompleteness,
          profileMissing: store.profileMissingSteps,
        );
        final percent = verificationPercent(steps);
        final done = steps.where((s) => s.status == StepStatus.done).length;
        return Scaffold(
          appBar: AppBar(title: const Text('Verification checklist')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Everything left to fully activate your account, in one place.',
                style: TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            percent == 100
                                ? 'You are fully verified'
                                : 'Your progress',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            '$percent% · $done of ${steps.length} done',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: percent / 100,
                        minHeight: 10,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < steps.length; i++)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              child: Text(
                                steps[i].status == StepStatus.done
                                    ? '✓'
                                    : '${i + 1}',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                steps[i].title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            Chip(
                              label: Text(switch (steps[i].status) {
                                StepStatus.done => 'Done',
                                StepStatus.pending => 'Under review',
                                StepStatus.rejected => 'Needs action',
                                StepStatus.todo => 'To do',
                              }),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(steps[i].detail),
                        if (steps[i].actionLabel != null) ...[
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () =>
                                Nav.go(context, steps[i].actionRoute!),
                            child: Text(steps[i].actionLabel!),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Stuck on a step?',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Email support and tell us which step is not working.',
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => launchUrl(
                          Uri.parse(
                            'mailto:$supportEmail?subject=Talaash%20verification%20help',
                          ),
                        ),
                        child: const Text('Contact support'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
