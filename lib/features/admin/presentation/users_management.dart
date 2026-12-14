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
 for(final m in s.members)TCard(child:ListTile(leading:avatar(m.name),title:Text(m.name),subtitle:Text('${m.skill} · ${m.blocked?'Restricted':'Active'}'),trailing:const Icon(Icons.chevron_right),onTap:(){s.activeMemberId=m.id;Nav.go(context,'user_details');}))
 ]);
  }
}

