import 'package:flutter/material.dart';
import '../../core/router.dart';
import '../../data/store.dart';
import '../../widgets/pieces.dart';

class ClientHomePage extends StatelessWidget {
  const ClientHomePage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Create something great.',subtitle:'Find the right emerging talent for your next idea.',tag:'CLIENT / DASHBOARD',children:[
 HeroBanner(heading:'Your idea. Their talent.',caption:'Post a project and discover qualified students within your budget.',cta:'Post a project',onTap:()=>Nav.go(context,'post_project')),
 Row(children:[StatTile('${s.projects.length}','Projects',icon:Icons.work_outline),const SizedBox(width:8),StatTile('${s.applications.length}','Applications',icon:Icons.assignment_outlined)]),
 sectionHeader('Recent projects','Manage',()=>Nav.go(context,'my_projects')),
 for(final p in s.projects.take(2))projectTile(context,p),TButton('Discover talent',outline:true,icon:Icons.people_outline,onTap:()=>Nav.go(context,'talent_search'))
 ]);
  }
}

