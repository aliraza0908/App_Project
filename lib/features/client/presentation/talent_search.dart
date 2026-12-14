import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class TalentSearchPage extends StatelessWidget {
  const TalentSearchPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final result=s.members.where((m)=>!m.blocked&&m.semester>=s.minSemester&&m.rate<=s.maxRate&&(s.search.isEmpty||'${m.name} ${m.skill}'.toLowerCase().contains(s.search.toLowerCase()))).toList();return TPage(title:'Find your collaborator.',subtitle:'Search emerging talent by skill, semester and budget.',tag:'CLIENT / TALENT',children:[
 TCard(child:TextField(decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Search talent or skills'),onChanged:(v){s.search=v;s.refresh();})),
 TButton('Advanced filters',outline:true,icon:Icons.tune,onTap:()=>Nav.go(context,'talent_filters')),space,sectionHeader('${result.length} matching people'),
 if(s.loading&&s.members.isEmpty)const SkeletonList(),for(final m in result)memberTile(context,m),if(!s.loading&&result.isEmpty)const EmptyState(icon:Icons.person_search_outlined,title:'No profiles match',message:'Try a wider budget or semester range, or clear the search.'),
 TButton('See talent recommendations',onTap:()=>Nav.go(context,'ai_recommendations'),icon:Icons.auto_awesome)
 ]);
  }
}

