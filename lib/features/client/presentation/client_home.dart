import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class ClientHomePage extends StatelessWidget {
  const ClientHomePage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final mine=s.projects.where((p)=>p.ownerId==s.uid).toList();
    return TPage(title:'Create something great.',subtitle:'Find the right emerging talent for your next idea.',tag:'CLIENT / DASHBOARD',children:[
 HeroBanner(heading:'Your idea. Their talent.',caption:'Post a project and discover qualified students within your budget.',cta:'Post a project',onTap:()=>Nav.go(context,'post_project')),
 Row(children:[StatTile('${mine.length}','Projects',icon:Icons.work_outline),const SizedBox(width:8),StatTile('${s.applications.length}','Applications',icon:Icons.assignment_outlined)]),
 sectionHeader('Recent projects','Manage',()=>Nav.go(context,'my_projects')),
 for(final p in mine.take(2))projectTile(context,p),if(mine.isEmpty)TCard(child:secondary('No projects yet. Post your first brief to attract student talent.')),TButton('Discover talent',outline:true,icon:Icons.people_outline,onTap:()=>Nav.go(context,'talent_search'))
 ]);
  }
}

