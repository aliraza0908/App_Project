import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../product/presentation/product_screens.dart';

class MyProfilePage extends StatelessWidget {
  const MyProfilePage({super.key});

  Future<void> _requestVerification(BuildContext context) async {
    final controller = TextEditingController();
    final store = TalaashScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Request verification'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Enter your university and student ID / registration number. An admin checks it before the tick is granted.'),
          const SizedBox(height: 14),
          TextField(controller: controller, decoration: const InputDecoration(labelText: 'University + student ID')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Submit')),
        ],
      ),
    );
    if (ok != true || controller.text.trim().isEmpty) return;
    await store.requestVerification(controller.text);
    if (context.mounted) toast(context, 'Verification request sent to admin');
  }

  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:s.name,subtitle:s.about,tag:'STUDENT / PROFILE',children:[
 TCard(color:Pal.lilac,child:Column(children:[avatar(s.name,radius:42,photoUrl:s.photoUrl),space,Row(mainAxisAlignment:MainAxisAlignment.center,children:[tTitle(s.name,size:26),if(s.myVerified)...[const SizedBox(width:7),verifiedTick(size:24)]]),secondary('Semester ${s.semester} · Student'),if(s.myRatingCount>0)...[const SizedBox(height:8),Row(mainAxisAlignment:MainAxisAlignment.center,children:[ratingStars(s.myRatingAverage),const SizedBox(width:8),Text('${s.myRatingAverage.toStringAsFixed(1)} (${s.myRatingCount} reviews)')])],space,tag(s.skills)])),
 ProfileCompletenessCard(percent:s.profileCompleteness,onTap:()=>Nav.go(context,'edit_profile')),
 Row(children:[StatTile('${s.portfolio.length}','Projects',icon:Icons.collections_bookmark_outlined),const SizedBox(width:8),StatTile('${s.members.where((m)=>m.connected).length}','Connections',icon:Icons.people_outline)]),
 Row(children:[StatTile('${s.myFollowers}','Followers',icon:Icons.people_outline),const SizedBox(width:8),StatTile('${s.myFollowing}','Following',icon:Icons.person_add_alt_1),const SizedBox(width:8),StatTile('${s.myProfileViews}','Profile views',icon:Icons.visibility_outlined)]),
 TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
  Row(children:[sellerLevelBadge(s.mySellerLevel),const SizedBox(width:8),if(s.isPremium)premiumBadge()]),
  const SizedBox(height:10),
  secondary('${s.myCompletedOrders} completed orders · ${s.myEndorsements} endorsed skills. Seller level is earned from real orders and reviews.'),
  if(s.myApprovedEndorsements.isNotEmpty)...[const SizedBox(height:12),Wrap(spacing:7,runSpacing:7,children:[for(final e in s.myApprovedEndorsements)endorsedSkillChip(e.skill,e.endorserName)])],
  const SizedBox(height:14),
  Row(children:[Expanded(child:TButton('Endorsements',outline:true,icon:Icons.school_outlined,onTap:()=>Nav.go(context,'endorsements'))),const SizedBox(width:10),Expanded(child:TButton('Gig analytics',outline:true,icon:Icons.auto_graph_outlined,onTap:()=>Nav.go(context,'gig_analytics')))]),
 ])),
 TButton('Edit my profile',icon:Icons.edit_outlined,onTap:()=>Nav.go(context,'edit_profile')),space,
 TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
  Row(children:[const Icon(Icons.verified_outlined,color:Pal.purple),const SizedBox(width:9),Expanded(child:tTitle('Verification tick',size:18))]),
  const SizedBox(height:8),
  secondary(s.myVerified ? 'Your profile is verified. The blue tick shows next to your name across Talaash.'
      : s.myVerificationStatus=='pending' ? 'Your verification request is with the admin. The tick appears here once approved.'
      : 'Submit your student ID details and an admin will verify your profile with a blue tick.'),
  if(!s.myVerified && s.myVerificationStatus!='pending')...[const SizedBox(height:12),
   TButton('Request verification',icon:Icons.badge_outlined,onTap:()=>_requestVerification(context))],
 ])),
 TCard(color:Pal.lilac,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
  Row(children:[const Icon(Icons.workspace_premium_outlined,color:Pal.gold),const SizedBox(width:9),Expanded(child:tTitle('Talaash Premium',size:18)),tag(s.isPremium?'ACTIVE':'PLANS')]),
  const SizedBox(height:8),
  secondary(s.isPremium?'Premium is active on your account.':'Priority matching, profile boost and lower escrow fees. Pay by JazzCash/Easypaisa; an admin verifies your TID before activation.'),
  const SizedBox(height:12),
  TButton(s.isPremium?'View Premium':'See Premium plans',icon:Icons.workspace_premium_outlined,onTap:()=>Nav.go(context,'premium_plans')),
 ])),
 TButton('See portfolio',outline:true,onTap:()=>Nav.go(context,'portfolio'))
 ]);
  }
}

