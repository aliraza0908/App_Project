import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class ExploreFeedPage extends StatelessWidget {
  const ExploreFeedPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Explore feed',subtitle:'Discover what the Talaash community is building.',tag:'COMMUNITY / FEED',children:[
 TButton('Create a post',icon:Icons.edit_square,onTap:()=>Nav.go(context,'create_post')),
 space,for(final p in s.posts.where((p)=>!s.onlySavedFeed||p.saved))postTile(context,p),
 if(s.posts.isEmpty)TCard(child:secondary('No posts yet. Share the first update.'))
]);
  }
}

