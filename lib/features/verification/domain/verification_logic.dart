/// Self-verification checklist logic (English only, real status only).
enum StepStatus { done, pending, rejected, todo }

class VerificationStep {
  final String key, title, detail;
  final StepStatus status;
  final String? actionLabel, actionRoute;
  const VerificationStep(
    this.key,
    this.title,
    this.detail,
    this.status, [
    this.actionLabel,
    this.actionRoute,
  ]);
}

List<VerificationStep> verificationSteps({
  required String role,
  required bool emailVerified,
  required bool studentVerified,
  required String studentStatus,
  required String rejectionReason,
  required String rollNumber,
  required String companyStatus,
  required String companyRejectionReason,
  required int profilePercent,
  required List<String> profileMissing,
}) {
  final steps = <VerificationStep>[
    emailVerified
        ? const VerificationStep(
            'email',
            'Email verified',
            'Your email address is confirmed.',
            StepStatus.done,
          )
        : const VerificationStep(
            'email',
            'Verify your email',
            'Enter the code we emailed you. You can resend it on the verification screen.',
            StepStatus.todo,
            'Verify email',
            'email_verification',
          ),
  ];
  if (role != 'client') {
    if (studentVerified || studentStatus == 'verified') {
      steps.add(
        const VerificationStep(
          'student',
          'Student verified',
          'Your student status is approved.',
          StepStatus.done,
        ),
      );
    } else if (studentStatus == 'pending') {
      steps.add(
        const VerificationStep(
          'student',
          'Student card under review',
          'Your card is with our team. You can browse meanwhile; posting, applying and messaging open after approval.',
          StepStatus.pending,
          'Upload a clearer card',
          'my_profile',
        ),
      );
    } else if (studentStatus == 'rejected') {
      steps.add(
        VerificationStep(
          'student',
          'Student card not approved',
          rejectionReason.isNotEmpty
              ? rejectionReason
              : 'Please upload a clear photo of the front of your student card again.',
          StepStatus.rejected,
          'Upload card again',
          'my_profile',
        ),
      );
    } else {
      steps.add(
        VerificationStep(
          'student',
          'Verify you are a student',
          rollNumber.trim().isEmpty
              ? 'Add your roll number and upload a clear photo of the front of your student card.'
              : 'Upload a clear photo of the front of your student card.',
          StepStatus.todo,
          'Upload student card',
          'my_profile',
        ),
      );
    }
  } else {
    if (companyStatus == 'approved') {
      steps.add(
        const VerificationStep(
          'company',
          'Company approved',
          'Your company page is approved. You can post opportunities and gigs.',
          StepStatus.done,
        ),
      );
    } else if (companyStatus == 'rejected') {
      steps.add(
        VerificationStep(
          'company',
          'Company not approved',
          companyRejectionReason.isNotEmpty
              ? companyRejectionReason
              : 'Complete your company page with real details, then contact support for a new review.',
          StepStatus.rejected,
          'Complete company page',
          'client_profile',
        ),
      );
    } else {
      steps.add(
        const VerificationStep(
          'company',
          'Company approval pending',
          'Our team is reviewing your company page. Complete every detail so the review is faster; posting opens after approval.',
          StepStatus.pending,
          'Complete company page',
          'client_profile',
        ),
      );
    }
  }
  steps.add(
    profileMissing.isEmpty
        ? const VerificationStep(
            'profile',
            'Profile complete',
            'Your profile has everything needed to build trust.',
            StepStatus.done,
          )
        : VerificationStep(
            'profile',
            'Complete your profile ($profilePercent%)',
            'Still missing: ${profileMissing.join(', ')}.',
            StepStatus.todo,
            'Complete profile',
            role == 'client' ? 'client_profile' : 'edit_profile',
          ),
  );
  return steps;
}

int verificationPercent(List<VerificationStep> steps) => steps.isEmpty
    ? 0
    : (steps.where((s) => s.status == StepStatus.done).length *
              100 /
              steps.length)
          .round();
const supportEmail = 'hello@talaash.microx.tech';
