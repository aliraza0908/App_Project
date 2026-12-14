import 'package:flutter/material.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class ProjectsModerationPage extends StatelessWidget {
  const ProjectsModerationPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Project moderation',subtitle:'Review project quality and publication status.',tag:'ADMIN / PROJECTS',children:[
 for(final p in s.projects)TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[tTitle(p.title,size:18),secondary('PKR ${p.budget} · ${p.client}'),space,Wrap(spacing:8,children:[for(final status in ['Open','Paused','Closed'])ActionChip(label:Text(status),onPressed:()=>s.setProjectStatus(p,status))]),space,TextButton.icon(onPressed:()=>s.deleteProject(p),icon:const Icon(Icons.delete_outline),label:const Text('Delete project'))]))
 ]);
  }
}

