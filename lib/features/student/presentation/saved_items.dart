import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class SavedItemsPage extends StatelessWidget {
  const SavedItemsPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final pp=s.posts.where((p)=>p.saved).toList(),gg=s.gigs.where((g)=>g.saved).toList(),jj=s.projects.where((p)=>s.savedProjects.contains(p.id)).toList();return TPage(title:'Saved items',subtitle:'Keep your favourite opportunities close.',tag:'STUDENT / BOOKMARKS',children:[
 sectionHeader('Saved posts'),for(final p in pp)postTile(context,p),sectionHeader('Saved gigs'),for(final g in gg)gigTile(context,g),sectionHeader('Saved projects'),for(final p in jj)projectTile(context,p),
 if(pp.isEmpty&&gg.isEmpty&&jj.isEmpty)EmptyState(icon:Icons.bookmark_border_rounded,title:'Nothing saved yet',message:'Tap a bookmark on any gig, project or post to save it here.',ctaLabel:'Discover gigs',onCta:()=>Nav.go(context,'discover_gigs'))
 ]);
  }
}

