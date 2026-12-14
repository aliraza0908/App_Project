import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class GigDetailsPage extends StatelessWidget {
  const GigDetailsPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final g=s.gig(s.activeGigId);if(g==null)return const TPage(title:'Gig unavailable',children:[]);return TPage(title:g.title,subtitle:'Offered by ${g.owner}',tag:'SERVICES / DETAILS',children:[
 TCard(color:Pal.lilac,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[tag(g.category),space,tTitle('Starting at PKR ${g.price}',size:28),space,secondary(g.description)])),
 TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[tTitle('What is included?'),space,secondary('Consultation, milestone planning and deliverable handoff.'),space,TButton('Apply to gig',onTap:(){s.applyProjectMode=false;Nav.go(context,'apply_to_gig');})])),
 if(g.owner==s.name)TButton('Manage in My Gigs',outline:true,icon:Icons.edit_outlined,onTap:()=>Nav.go(context,'my_gigs'))
 ]);
  }
}

