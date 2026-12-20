import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../product/presentation/product_screens.dart';

class TalentProfilePage extends StatelessWidget {
  const TalentProfilePage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final m=s.member(s.activeMemberId);if(m==null)return const TPage(title:'Profile not found',children:[]);
    WidgetsBinding.instance.addPostFrameCallback((_)=>s.recordProfileView(m));
    return TPage(title:m.name,subtitle:m.skill,tag:'TALENT / PROFILE',children:[
 TCard(color:Pal.lilac,child:Column(children:[avatar(m.name,radius:44,photoUrl:m.photoUrl),space,Row(mainAxisAlignment:MainAxisAlignment.center,children:[tTitle(m.name,size:25),if(m.verified)...[const SizedBox(width:7),verifiedTick(size:22)]]),secondary('Semester ${m.semester} · ${m.skill}'),const SizedBox(height:10),Wrap(alignment:WrapAlignment.center,spacing:8,children:[sellerLevelBadge(m.sellerLevel),if(m.premium)premiumBadge()]),space,tTitle('From PKR ${m.rate}',size:20)])),
 if(m.followers>0||m.profileViews>0||m.endorsements>0)Row(children:[
  if(m.followers>0)StatTile('${m.followers}','Followers',icon:Icons.people_outline),
  if(m.followers>0&&(m.profileViews>0||m.endorsements>0))const SizedBox(width:8),
  if(m.profileViews>0)StatTile('${m.profileViews}','Profile views',icon:Icons.visibility_outlined),
  if(m.profileViews>0&&m.endorsements>0)const SizedBox(width:8),
  if(m.endorsements>0)StatTile('${m.endorsements}','Endorsements',icon:Icons.verified_outlined),
 ]),
 TButton(m.followingByMe?'Following':'Follow',icon:m.followingByMe?Icons.check_rounded:Icons.person_add_alt_1,onTap:()=>s.toggleFollow(m)),space,
 TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[tTitle('About ${m.name.split(' ').first}'),space,secondary('Motivated student creating meaningful projects and expanding professional skills.'),space,secondary('Available for internship, freelance and collaboration opportunities.')])),
 TButton(m.shortlisted?'Remove from shortlist':'Add to shortlist',icon:Icons.bookmark_outline,onTap:()=>s.toggleShortlist(m)),space,
 TButton(m.connected?'Disconnect':'Connect',outline:true,icon:Icons.person_add_alt_1,onTap:()=>s.toggleConnection(m)),space,
 TButton('Message',icon:Icons.chat_bubble_outline,onTap:() async {await TalaashScope.messages(context).startChatWith(m);if(context.mounted)Nav.go(context,'chat_conversation');})
 ]);
  }
}

