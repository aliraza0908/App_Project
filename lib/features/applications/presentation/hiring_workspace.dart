import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class HiringWorkspacePage extends StatelessWidget {
  const HiringWorkspacePage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final received=s.applications.where((a)=>a.ownerId==s.uid).toList();
    return TPage(title:'Hiring workspace',subtitle:'Turn applications into your next collaboration.',tag:'CLIENT / HIRING',children:[
 Row(children:[StatTile('${received.length}','Applications',icon:Icons.assignment_outlined),const SizedBox(width:8),StatTile('${s.members.where((m)=>m.shortlisted).length}','Shortlisted',icon:Icons.bookmark_outline)]),
 sectionHeader('Active applications'),
 for(final a in received)TCard(child:ListTile(title:Text(a.targetTitle.isNotEmpty?a.targetTitle:(s.project(a.projectId)?.title??'Project')),subtitle:Text('Status: ${a.status}'),trailing:PopupMenuButton<String>(onSelected:(v)=>s.updateApplication(a,v),itemBuilder:(_)=>[for(final v in ['Pending','Shortlisted','Accepted','Completed','Rejected'])PopupMenuItem(value:v,child:Text(v))]))),
 TButton('Review all applications',onTap:()=>Nav.go(context,'applications_received'))
 ]);
  }
}

