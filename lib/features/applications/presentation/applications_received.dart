import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class ApplicationsReceivedPage extends StatelessWidget {
  const ApplicationsReceivedPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final received=s.applications.where((a)=>a.ownerId==s.uid).toList();
    return TPage(title:'Applications received',subtitle:'Review submissions and decide the next step.',tag:'CLIENT / APPLICATIONS',children:[
 for(final a in received)TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[tTitle(a.targetTitle.isNotEmpty?a.targetTitle:(s.project(a.projectId)?.title??'Project'),size:19),space,secondary(a.message),space,tag(a.status),space,Wrap(spacing:6,children:[for(final status in ['Shortlisted','Accepted','Rejected'])TextButton(onPressed:()=>s.updateApplication(a,status),child:Text(status))])])),
 if(s.loading&&received.isEmpty)const SkeletonList(count:2),if(!s.loading&&received.isEmpty)EmptyState(icon:Icons.inbox_outlined,title:'No applications yet',message:'Publish a project to attract student collaborators.',ctaLabel:'Post a project',onCta:()=>Nav.go(context,'post_project'))
 ]);
  }
}

