import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/data/matching.dart';
import 'package:talaash_app/data/store.dart';

void main() {
  test(
    'Matching prefers relevant skills and budget, not only lowest price',
    () {
      final project = TProject(
        1,
        'Flutter dashboard',
        'Development',
        20000,
        'A useful project',
        'Client',
      );
      final candidates = [
        TMember(1, 'Writer', 'Copywriting', 4, 5000),
        TMember(2, 'Flutter student', 'Flutter Development', 5, 15000),
        TMember(
          3,
          'Blocked dev',
          'Flutter Development',
          6,
          10000,
          blocked: true,
        ),
      ];
      final matches = recommendTalent(project, candidates);
      expect(matches.length, 2);
      expect(matches.first.member.name, 'Flutter student');
      expect(matches.first.score, greaterThan(matches.last.score));
      expect(matches.any((m) => m.member.blocked), false);
    },
  );
}
