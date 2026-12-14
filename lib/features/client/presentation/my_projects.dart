import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class MyProjectsPage extends StatelessWidget {
  const MyProjectsPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    if(s.role=='student') {
      final matches=s.projects.where((p)=>p.status=='Open'&&(s.category=='All'||p.category==s.category)).toList();
      return TPage(title:'Find your next opportunity',subtitle:'Client project briefs open for student applications.',tag:'STUDENT / PROJECTS',children:[
        HeroBanner(heading:'A small beginning. Real possibilities.',caption:'Explore projects that value emerging talent.',cta:'My applications',onTap:()=>Nav.go(context,'my_applications')),
        categoryChips(context),space,sectionHeader('${matches.length} open projects'),
        for(final p in matches)projectTile(context,p),
        if(matches.isEmpty)TCard(child:secondary('No matching open projects. Try another category.')),
      ]);
    }
    final mine=s.projects.where((p)=>p.ownerId==s.uid).toList();
    return TPage(title:'My projects',subtitle:'Track and refine your published briefs.',tag:'CLIENT / PROJECTS',children:[
      TButton('Post another project',icon:Icons.add,onTap:()=>Nav.go(context,'post_project')),space,
      if(mine.isEmpty)TCard(child:secondary('You have not posted a project yet.')),
      for(final p in mine)
        TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          tTitle(p.title),secondary('PKR ${p.budget} · ${p.status}'),space,
          Row(children:[TButton('Edit',icon:Icons.edit,onTap:(){s.activeProjectId=p.id;Nav.go(context,'edit_project');}),
            const SizedBox(width:8),IconButton(tooltip:'Delete project',onPressed:()=>s.deleteProject(p),icon:const Icon(Icons.delete_outline,color:Colors.redAccent))]),
        ])),
    ]);
  }
}

