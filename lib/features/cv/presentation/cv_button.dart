import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../../data/store.dart';
import '../data/cv_pdf_builder.dart';
import '../domain/cv_data.dart';

/// One tap: build the CV from my profile and open the share sheet.
class CvButton extends StatefulWidget {
  const CvButton({super.key});

  @override
  State<CvButton> createState() => _CvButtonState();
}

class _CvButtonState extends State<CvButton> {
  bool _busy = false;

  Future<void> _create() async {
    final s = TalaashScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final cv = CvData(
        name: s.name,
        headline: s.headline,
        email: s.email,
        phone: s.phone,
        location: s.location,
        about: s.about,
        skills: s.skills,
        education: s.education,
        experience: s.experience,
        internships: s.internships,
        projects: s.profileProjects,
        certificates: s.certificates,
        achievements: s.achievements,
      );
      await Printing.sharePdf(
        bytes: await buildCvPdf(cv),
        filename: cv.fileName,
      );
    } catch (e) {
      debugPrint('CV: $e');
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not create the CV. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _busy ? null : _create,
        icon: _busy
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.picture_as_pdf_outlined),
        label: Text(_busy ? 'Creating CV...' : 'Download CV (PDF)'),
      ),
    ),
  );
}
