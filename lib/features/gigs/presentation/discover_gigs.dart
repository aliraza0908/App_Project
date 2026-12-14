import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class DiscoverGigsPage extends StatelessWidget {
  const DiscoverGigsPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final visible=s.gigs.where((g)=>s.category=='All'||g.category==s.category).toList();return TPage(title:'Find work that fits you.',subtitle:'Explore services and student-first opportunities.',tag:'STUDENT / GIGS',children:[categoryChips(context),space,
 sectionHeader('${visible.length} services available'),for(final g in visible)gigTile(context,g),
 if(visible.isEmpty)TCard(child:secondary('No services match this category. Try another filter.')),
 TButton('Create your own gig',icon:Icons.add,onTap:()=>Nav.go(context,'create_gig'))]);
  }
}

