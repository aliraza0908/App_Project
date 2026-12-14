import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class ProjectDetailsPage extends StatelessWidget {
  const ProjectDetailsPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final p=s.project(s.activeProjectId);if(p==null)return const TPage(title:'Project unavailable',children:[]);return TPage(title:p.title,subtitle:p.client,tag:'CLIENT / PROJECT DETAILS',children:[
 TCard(color:Pal.lilac,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[tag(p.category),space,tTitle('PKR ${p.budget}',size:27),space,secondary(p.description),space,tag(p.status)])),
 TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[tTitle('Scope & expectations'),space,secondary('Students can review this brief and send a relevant application.'),space,TButton('Apply to this project',onTap:(){s.applyProjectMode=true;Nav.go(context,'apply_to_gig');},icon:Icons.send_outlined)])),
 if(s.role=='client')TButton('Edit project',outline:true,icon:Icons.edit_outlined,onTap:()=>Nav.go(context,'edit_project')),
 ]);
  }
}

