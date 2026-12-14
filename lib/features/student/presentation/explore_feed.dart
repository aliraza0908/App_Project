import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class ExploreFeedPage extends StatelessWidget {
  const ExploreFeedPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Explore feed',subtitle:'Discover what the Talaash community is building.',tag:'COMMUNITY / FEED',children:[
 TButton('Create a post',icon:Icons.edit_square,onTap:()=>Nav.go(context,'create_post')),
 space,if(s.loading&&s.posts.isEmpty)const SkeletonList(),for(final p in s.posts.where((p)=>!s.onlySavedFeed||p.saved))postTile(context,p),
 if(!s.loading&&s.posts.isEmpty)EmptyState(icon:Icons.dynamic_feed_outlined,title:'No posts yet',message:'Share the first update with the Talaash community.',ctaLabel:'Create a post',onCta:()=>Nav.go(context,'create_post'))
]);
  }
}

