import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class TalentProfilePage extends StatelessWidget {
  const TalentProfilePage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final m=s.member(s.activeMemberId);if(m==null)return const TPage(title:'Profile not found',children:[]);return TPage(title:m.name,subtitle:m.skill,tag:'TALENT / PROFILE',children:[
 TCard(color:Pal.lilac,child:Column(children:[avatar(m.name,radius:44),space,tTitle(m.name,size:25),secondary('Semester ${m.semester} · ${m.skill}'),space,tTitle('From PKR ${m.rate}',size:20)])),
 TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[tTitle('About ${m.name.split(' ').first}'),space,secondary('Motivated student creating meaningful projects and expanding professional skills.'),space,secondary('Available for internship, freelance and collaboration opportunities.')])),
 TButton(m.shortlisted?'Remove from shortlist':'Add to shortlist',icon:Icons.bookmark_outline,onTap:()=>s.toggleShortlist(m)),space,
 TButton(m.connected?'Disconnect':'Connect',outline:true,icon:Icons.person_add_alt_1,onTap:()=>s.toggleConnection(m)),space,
 TButton('Message',icon:Icons.chat_bubble_outline,onTap:() async {await TalaashScope.messages(context).startChatWith(m);if(context.mounted)Nav.go(context,'chat_conversation');})
 ]);
  }
}

