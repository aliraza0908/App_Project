import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/cv_data.dart';

Future<Uint8List> buildCvPdf(CvData cv) {
  final doc = pw.Document();
  const accent = PdfColors.teal800;

  pw.Widget heading(String title) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
    child: pw.Text(
      title.toUpperCase(),
      style: pw.TextStyle(
        color: accent,
        fontSize: 12,
        fontWeight: pw.FontWeight.bold,
      ),
    ),
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (_) => [
        pw.Text(
          cvText(cv.name),
          style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold),
        ),
        if (cvText(cv.headline).isNotEmpty)
          pw.Text(cvText(cv.headline), style: const pw.TextStyle(fontSize: 13)),
        pw.SizedBox(height: 4),
        pw.Text(
          cvText(cv.contactLine),
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
        ),
        pw.Divider(color: accent),
        if (cvText(cv.about).isNotEmpty) ...[
          heading('Profile'),
          pw.Paragraph(text: cvText(cv.about)),
        ],
        if (cv.skillList.isNotEmpty) ...[
          heading('Skills'),
          pw.Text(cvText(cv.skillList.join(', '))),
        ],
        for (final section in cv.sections.entries) ...[
          heading(section.key),
          for (final entry in section.value) ...[
            pw.Text(
              cvText(entry.title),
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            if (cvText('${entry.detail} ${entry.year}').isNotEmpty)
              pw.Text(
                cvText(
                  [
                    entry.detail,
                    entry.year,
                  ].where((s) => s.isNotEmpty).join(' - '),
                ),
              ),
            pw.SizedBox(height: 6),
          ],
        ],
      ],
    ),
  );
  return doc.save();
}
