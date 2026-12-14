import 'package:flutter/material.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class MyApplicationsPage extends StatelessWidget {
  const MyApplicationsPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'My applications',subtitle:'A simple overview of your ongoing opportunities.',tag:'STUDENT / APPLICATIONS',children:[
 sectionHeader('Gig applications · ${s.gigApplications.length}'),
 for(final entry in s.gigApplications.entries)TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[tTitle(s.gig(entry.key)?.title??'Gig',size:18),space,secondary(entry.value),space,tag('Submitted')])),
 sectionHeader('Project applications'),
 for(final app in s.applications.where((a)=>a.memberId==0))TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[tTitle(app.targetTitle.isNotEmpty?app.targetTitle:(s.project(app.projectId)?.title??'Project'),size:18),space,secondary(app.message),space,tag(app.status)])),
 if(s.gigApplications.isEmpty&&s.applications.where((a)=>a.memberId==0).isEmpty)TCard(child:secondary('You have not applied yet. Discover gigs to get started.'))
 ]);
  }
}

