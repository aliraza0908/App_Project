import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Platform overview',subtitle:'A safer, healthier community starts here.',tag:'ADMIN / DASHBOARD',children:[
 HeroBanner(heading:'Talaash control center.',caption:'Review activity, reports and community health in one place.',cta:'Open reports',onTap:()=>Nav.go(context,'reports_center')),
 Row(children:[StatTile('${s.members.length}','Members',icon:Icons.people_outline),const SizedBox(width:8),StatTile('${s.posts.length}','Posts',icon:Icons.article_outlined)]),
 Row(children:[StatTile('${s.projects.length}','Projects',icon:Icons.work_outline),const SizedBox(width:8),StatTile('${s.reports.where((r)=>!r.resolved).length}','Open reports',icon:Icons.flag_outlined)]),
 Row(children:[StatTile('${s.pendingVerificationPayments.length}','Payments to verify',icon:Icons.verified_outlined)]),
 TButton('Verify payments',onTap:()=>Nav.go(context,'payment_verification')),
 const SizedBox(height:8),
 TButton('Manage users',outline:true,onTap:()=>Nav.go(context,'users_management'))
 ]);
  }
}

