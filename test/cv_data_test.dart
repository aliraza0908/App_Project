import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/cv/domain/cv_data.dart';
import 'package:talaash_app/shared/models/app_entities.dart';

void main() {
  test('empty contact details and sections are left out', () {
    const cv = CvData(
        name: 'Sara',
        email: 's@x.com',
        education: [ProfileEntry(title: 'BSCS')]);
    expect(cv.contactLine, 's@x.com');
    expect(cv.sections.keys, ['Education']);
  });

  test('skills and file name are cleaned', () {
    const cv = CvData(name: ' Sara Ali ', skills: 'Flutter, , Dart ');
    expect(cv.skillList, ['Flutter', 'Dart']);
    expect(cv.fileName, 'Sara_Ali_CV.pdf');
  });

  test('characters the PDF font cannot draw are handled', () {
    expect(cvText('Sara\u2019s app \u{1F600}'), "Sara's app");
  });
}
