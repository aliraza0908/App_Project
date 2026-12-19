import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class UsersManagementPage extends StatelessWidget {
  const UsersManagementPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'User management',subtitle:'Review community members and safety status.',tag:'ADMIN / USERS',children:[
 sectionHeader('${s.members.length} members'),
 if(s.members.isEmpty)TCard(child:secondary('No members have joined yet.')),
 for(final m in s.members)TCard(child:ListTile(leading:avatar(m.name),title:Text(m.name),subtitle:Text('${m.skill} · ${m.verified?'Verified':m.verificationStatus=='pending'?'Verification pending':m.blocked?'Restricted':'Active'}'),trailing:Row(mainAxisSize:MainAxisSize.min,children:[
   if(m.verificationStatus=='pending' && !m.verified)
     IconButton(tooltip:'Approve verification tick',icon:const Icon(Icons.verified_rounded,color:Color(0xFF1D9BF0)),
       onPressed:() async {await s.adminSetVerified(m,true); if(context.mounted) toast(context,'${m.name} is now verified');}),
   if(m.verified)
     IconButton(tooltip:'Remove verification tick',icon:const Icon(Icons.verified_outlined),
       onPressed:() async {await s.adminSetVerified(m,false); if(context.mounted) toast(context,'Tick removed');}),
   const Icon(Icons.chevron_right)]),
 onTap:(){s.activeMemberId=m.id;Nav.go(context,'user_details');}))
 ]);
  }
}

