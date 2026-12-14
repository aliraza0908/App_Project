import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class PaymentsOverviewPage extends StatelessWidget {
  const PaymentsOverviewPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Payment overview',subtitle:'Plan budgets across your projects.',tag:'CLIENT / BUDGETS',children:[
 TCard(color:Pal.lilac,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[smallLabel('TOTAL PLANNED PROJECT BUDGET'),tTitle('PKR ${s.projects.fold<int>(0,(sum,p)=>sum+p.budget)}',size:30),space,secondary('No payment gateway connected. This is a planning overview, not a wallet.') ])),
 sectionHeader('Project budget allocations'),
 for(final p in s.projects)TCard(child:ListTile(title:Text(p.title),subtitle:Text(p.category),trailing:Text('PKR ${p.budget}',style:const TextStyle(fontWeight:FontWeight.w700))))
 ]);
  }
}

