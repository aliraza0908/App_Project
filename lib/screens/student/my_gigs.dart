import 'package:flutter/material.dart';
import '../../core/router.dart';
import '../../data/store.dart';
import '../../widgets/pieces.dart';

class MyGigsPage extends StatelessWidget {
  const MyGigsPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final mine=s.gigs.where((g)=>g.owner==s.name).toList();return TPage(title:'My gigs',subtitle:'Manage the services you offer to clients.',tag:'STUDENT / SERVICES',children:[
 TButton('Create gig',icon:Icons.add,onTap:()=>Nav.go(context,'create_gig')),space,
 for(final g in mine)TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[tTitle(g.title),secondary('PKR ${g.price} · ${g.category}'),space,Row(children:[TButton('Edit',icon:Icons.edit,onTap:(){s.activeGigId=g.id;Nav.go(context,'edit_gig');}),const SizedBox(width:8),IconButton(onPressed:()=>s.deleteGig(g),icon:const Icon(Icons.delete_outline,color:Colors.redAccent))])])),
 if(mine.isEmpty)TCard(child:secondary('You have not created a gig yet.'))
 ]);
  }
}
