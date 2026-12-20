import 'store.dart';

/// Explainable rule-based ranking over real member profiles.
/// This is NOT a remote AI model; it runs on-device over hydrated data.
class TalentMatch {
  const TalentMatch(this.member,this.score,this.explanations);
  final TMember member;
  final int score;
  final List<String> explanations;
}

List<TalentMatch> recommendTalent(TProject project,List<TMember> candidates) {
  final target=project.category.toLowerCase();
  final budget=project.budget;
  final matches=<TalentMatch>[];
  for(final person in candidates.where((person)=>!person.blocked)) {
    final skill=person.skill.toLowerCase();
    final isCategoryMatch = switch(target) {
      'development'=>skill.contains('flutter')||skill.contains('development')||skill.contains('web'),
      'design'=>skill.contains('design')||skill.contains('ui/ux'),
      'ai & data'=>skill.contains('ai')||skill.contains('data'),
      'writing'=>skill.contains('writ')||skill.contains('copy'),
      'marketing'=>skill.contains('market')||skill.contains('brand'),
      _=>skill.contains(target),
    };
    final affordable=person.rate>0&&person.rate<=budget;
    final semesterFit=person.semester>=3;
    final explanations=<String>[
      if(isCategoryMatch)'Relevant ${project.category} skills',
      if(affordable)'Within your project budget',
      if(semesterFit)'Semester ${person.semester} experience',
      if(person.rate>0&&!affordable)'Rate above current budget',
      if(person.rate<=0)'Rate not set',
    ];
    final score=20+(isCategoryMatch?45:0)+(affordable?25:0)+(semesterFit?10:0);
    matches.add(TalentMatch(person,score.clamp(0,100).toInt(),explanations));
  }
  matches.sort((a,b){final byScore=b.score.compareTo(a.score);return byScore!=0?byScore:a.member.rate.compareTo(b.member.rate);});
  return matches;
}
