import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class ReportsCenterPage extends StatelessWidget {
  const ReportsCenterPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Safety reports',subtitle:'Track review outcomes and resolve reports.',tag:'ADMIN / REPORTS',children:[
 for(final r in s.reports)TCard(child:ListTile(leading:const Icon(Icons.flag_outlined,color:Pal.gold),title:Text(r.topic),subtitle:Text(r.resolved?'Resolved':'Needs review'),trailing:TextButton(onPressed:()=>s.toggleReport(r),child:Text(r.resolved?'Reopen':'Resolve')))),
 if(s.reports.isEmpty)TCard(child:secondary('No reports have been filed.'))
 ]);
  }
}

