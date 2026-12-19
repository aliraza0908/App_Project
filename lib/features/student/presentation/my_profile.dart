import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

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
  Row(children:[const Icon(Icons.workspace_premium_outlined,color:Pal.gold),const SizedBox(width:9),Expanded(child:tTitle('Talaash Premium',size:18)),tag('COMING SOON')]),
  const SizedBox(height:8),
  secondary('Priority matching, profile boost and lower escrow fees. Join the waitlist and we will notify you at launch — no payment now.'),
  const SizedBox(height:12),
  if(s.premiumWaitlist) secondary('You are on the Premium waitlist.')
  else TButton('Join Premium waitlist',icon:Icons.notifications_active_outlined,onTap:() async {await s.joinPremiumWaitlist(); if(context.mounted) toast(context,'Added to the Premium waitlist');}),
 ])),
 TButton('See portfolio',outline:true,onTap:()=>Nav.go(context,'portfolio'))
 ]);
  }
}

