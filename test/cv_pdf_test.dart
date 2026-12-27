import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/cv/data/cv_pdf_builder.dart';
import 'package:talaash_app/features/cv/domain/cv_data.dart';

void main() {
  test('builds a real PDF file', () async {
    final bytes = await buildCvPdf(const CvData(name: 'Sara', about: 'Hi'));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
