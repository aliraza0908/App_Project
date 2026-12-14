import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class UserDetailsPage extends StatelessWidget {
  const UserDetailsPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final m=s.member(s.activeMemberId);if(m==null)return const TPage(title:'User not found',children:[]);return TPage(title:'Review ${m.name}',subtitle:'Moderation tools for this profile.',tag:'ADMIN / USER DETAILS',children:[
 TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[avatar(m.name),const SizedBox(width:10),Expanded(child:tTitle(m.name))]),space,secondary('${m.skill} · Semester ${m.semester}'),space,tag(m.blocked?'Restricted':'Active')])),
 TButton(m.blocked?'Restore access':'Restrict account',color:m.blocked?Pal.olive:Pal.purple,icon:Icons.gpp_maybe,onTap:()=>s.toggleBlocked(m)),
 TCard(color:Pal.lilac,child:secondary('Restricting an account is recorded on your admin profile.'))
 ]);
  }
}

