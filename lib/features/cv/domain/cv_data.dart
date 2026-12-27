import '../../../shared/models/app_entities.dart';

/// What goes on the CV. Plain Dart, so it can be tested without a phone.
class CvData {
  const CvData({
    required this.name,
    this.headline = '',
    this.email = '',
    this.phone = '',
    this.location = '',
    this.about = '',
    this.skills = '',
    this.education = const [],
    this.experience = const [],
    this.internships = const [],
    this.projects = const [],
    this.certificates = const [],
    this.achievements = const [],
  });

  final String name, headline, email, phone, location, about, skills;
  final List<ProfileEntry> education, experience, internships, projects,
      certificates, achievements;

  String get contactLine => [email, phone, location]
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .join('  |  ');

  List<String> get skillList => skills
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  /// Only sections the user has filled in, in CV order.
  Map<String, List<ProfileEntry>> get sections => {
        if (experience.isNotEmpty) 'Experience': experience,
        if (internships.isNotEmpty) 'Internships': internships,
        if (projects.isNotEmpty) 'Projects': projects,
        if (education.isNotEmpty) 'Education': education,
        if (certificates.isNotEmpty) 'Certificates': certificates,
        if (achievements.isNotEmpty) 'Achievements': achievements,
      };

  String get fileName {
    final safe = name
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return safe.isEmpty ? 'CV.pdf' : '${safe}_CV.pdf';
  }
}

/// The built-in PDF font has only Latin letters: swap smart punctuation
/// and leave out anything it cannot draw (emoji, Urdu script).
String cvText(String value) => value
    .replaceAll(RegExp('[\u2018\u2019]'), "'")
    .replaceAll(RegExp('[\u201C\u201D]'), '"')
    .replaceAll(RegExp('[\u2013\u2014]'), '-')
    .replaceAll(RegExp(r'[^\x0A\x20-\x7E\u00A0-\u00FF]'), '')
    .trim();
