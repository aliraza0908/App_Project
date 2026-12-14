import 'package:flutter/material.dart';
import '../../data/store.dart';
import '../../widgets/pieces.dart';

class ApplicationsReceivedPage extends StatelessWidget {
  const ApplicationsReceivedPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Applications received',subtitle:'Review submissions and decide the next step.',tag:'CLIENT / APPLICATIONS',children:[
 for(final a in s.applications)TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[tTitle(s.project(a.projectId)?.title??'Project',size:19),space,secondary(a.message),space,tag(a.status),space,Wrap(spacing:6,children:[for(final status in ['Shortlisted','Accepted','Rejected'])TextButton(onPressed:()=>s.updateApplication(a,status),child:Text(status))])])),
 if(s.applications.isEmpty)TCard(child:secondary('No applications yet. Publish a project to attract collaborators.'))
 ]);
  }
}

