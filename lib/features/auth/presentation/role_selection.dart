import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class RoleSelectionPage extends StatelessWidget {
  const RoleSelectionPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'How will you use Talaash?',subtitle:'Select how you will use Talaash. You can switch roles later.',tag:'ACCOUNT / ROLE',nav:false,children:[
  for(final item in [('student','Student','Showcase skills and find projects',Icons.school_outlined),('client','Client','Hire emerging talent for your ideas',Icons.business_center_outlined),('admin','Admin','Moderate content and oversee activity',Icons.admin_panel_settings_outlined)])
  TCard(child:ListTile(contentPadding:EdgeInsets.zero,leading:Icon(item.$4,color:Pal.purple,size:31),title:Text(item.$2,style:const TextStyle(fontWeight:FontWeight.w700)),subtitle:Text(item.$3),trailing:const Icon(Icons.arrow_forward_ios,size:17),onTap:(){s.setRole(item.$1);Nav.go(context,'sign_in');}))
]);
  }
}

