import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class ShortlistedTalentPage extends StatelessWidget {
  const ShortlistedTalentPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final saved=s.members.where((m)=>m.shortlisted).toList();return TPage(title:'Your shortlist',subtitle:'Compare profiles before reaching out.',tag:'CLIENT / SHORTLIST',children:[
 for(final m in saved)TCard(child:Row(children:[avatar(m.name),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(m.name,style:const TextStyle(fontWeight:FontWeight.bold)),secondary(m.skill)])),IconButton(onPressed:()=>s.toggleShortlist(m),icon:const Icon(Icons.bookmark_remove_outlined))])),
 if(saved.isEmpty)TCard(child:secondary('Your shortlist is empty. Browse talent and save a profile.')),
 TButton('Find talent',onTap:()=>Nav.go(context,'talent_search'),icon:Icons.search)
 ]);
  }
}

