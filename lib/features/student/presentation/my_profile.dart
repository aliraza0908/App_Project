import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class MyProfilePage extends StatelessWidget {
  const MyProfilePage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:s.name,subtitle:s.about,tag:'STUDENT / PROFILE',children:[
 TCard(color:Pal.lilac,child:Column(children:[avatar(s.name,radius:42,photoUrl:s.photoUrl),space,tTitle(s.name,size:26),secondary('Semester ${s.semester} · Student'),if(s.myRatingCount>0)...[const SizedBox(height:8),Row(mainAxisAlignment:MainAxisAlignment.center,children:[ratingStars(s.myRatingAverage),const SizedBox(width:8),Text('${s.myRatingAverage.toStringAsFixed(1)} (${s.myRatingCount} reviews)')])],space,tag(s.skills)])),
 ProfileCompletenessCard(percent:s.profileCompleteness,onTap:()=>Nav.go(context,'edit_profile')),
 Row(children:[StatTile('${s.portfolio.length}','Projects',icon:Icons.collections_bookmark_outlined),const SizedBox(width:8),StatTile('${s.members.where((m)=>m.connected).length}','Connections',icon:Icons.people_outline)]),
 TButton('Edit my profile',icon:Icons.edit_outlined,onTap:()=>Nav.go(context,'edit_profile')),space,TButton('See portfolio',outline:true,onTap:()=>Nav.go(context,'portfolio'))
 ]);
  }
}

