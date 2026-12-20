import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class TalentFiltersPage extends StatelessWidget {
  const TalentFiltersPage({super.key});
  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    return TPage(
      title: 'Refine your search',
      subtitle: 'Find students who match your project requirements.',
      tag: 'CLIENT / FILTERS',
      children: [
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tTitle('Maximum rate: PKR ${s.maxRate}'),
              Slider(
                min: 5000,
                max: 50000,
                divisions: 9,
                value: s.maxRate.toDouble().clamp(5000.0, 50000.0).toDouble(),
                label: '${s.maxRate}',
                onChanged: (v) {
                  s.maxRate = v.toInt();
                  s.refresh();
                },
              ),
              space,
              tTitle('Minimum semester: ${s.minSemester}'),
              Slider(
                min: 1,
                max: 8,
                divisions: 7,
                value: s.minSemester.toDouble(),
                onChanged: (v) {
                  s.minSemester = v.toInt();
                  s.refresh();
                },
              ),
              space,
              TButton(
                'Show filtered talent',
                onTap: () => Nav.go(context, 'talent_search'),
              ),
              space,
              TButton(
                'Clear filters',
                outline: true,
                icon: Icons.filter_alt_off_outlined,
                onTap: () {
                  s.maxRate = 40000;
                  s.minSemester = 1;
                  s.search = '';
                  s.refresh();
                  Nav.go(context, 'talent_search');
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
