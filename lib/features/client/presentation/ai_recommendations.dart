import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../data/matching.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/media.dart';

class AiRecommendationsPage extends StatefulWidget {
  const AiRecommendationsPage({super.key});
  @override State<AiRecommendationsPage> createState()=>_AiRecommendationsPageState();
}
class _AiRecommendationsPageState extends State<AiRecommendationsPage> {
  int? selectedId;
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    if(s.projects.isEmpty)return const TPage(title:'Talent matching',subtitle:'Create a project first to see suggested talent.',children:[]);
    final current=selectedId==null?s.project(s.activeProjectId):s.project(selectedId);
    final project=current??s.projects.first;
    final matches=recommendTalent(project,s.members);
    return TPage(
      title:'Smart talent matches',
      subtitle:'Find relevant students for your project requirements.',
      tag:'CLIENT / EXPLAINABLE MATCH',
      children:[
        TCard(color:Pal.lilac,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[const Icon(Icons.auto_awesome,color:Pal.purple),const SizedBox(width:10),Expanded(child:tTitle('Local recommendations',size:18))]),
          space,secondary('These are transparent rule-based previews, NOT actual AI predictions. Matching uses skills, the project budget and semester only.'),
        ])),
        TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('Choose project brief',style:TextStyle(fontWeight:FontWeight.w700)),
          const SizedBox(height:10),
          DropdownButton<int>(value:project.id,isExpanded:true,items:[for(final p in s.projects)DropdownMenuItem(value:p.id,child:Text(p.title,overflow:TextOverflow.ellipsis))],onChanged:(id)=>setState(()=>selectedId=id)),
          secondary('Category: ${project.category} • Budget: PKR ${project.budget}'),
        ])),
        sectionHeader('${matches.length} suggested profiles'),
        for(final result in matches)
          TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[Portrait(result.member.name,radius:25),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[tTitle(result.member.name,size:17),secondary(result.member.skill)])),
              Text('${result.score}%',style:const TextStyle(color:Pal.purple,fontWeight:FontWeight.w800,fontSize:19))]),
            const SizedBox(height:11),LinearProgressIndicator(value:result.score/100,color:Pal.olive,backgroundColor:Pal.line,minHeight:6,borderRadius:BorderRadius.circular(8)),
            const SizedBox(height:11),Wrap(spacing:6,runSpacing:6,children:[for(final reason in result.explanations)tag(reason)]),
            const SizedBox(height:13),Row(children:[Expanded(child:secondary('From PKR ${result.member.rate}')),TButton('View profile',onTap:(){s.activeMemberId=result.member.id;Nav.go(context,'talent_profile');})]),
          ])),
        TButton('Open my shortlist',outline:true,onTap:()=>Nav.go(context,'shortlisted_talent')),
      ],
    );
  }
}

