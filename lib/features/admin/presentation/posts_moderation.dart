import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class PostsModerationPage extends StatelessWidget {
  const PostsModerationPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Review posts',subtitle:'Keep conversations constructive and relevant.',tag:'ADMIN / CONTENT',children:[
 for(final p in s.posts)TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(p.author,style:const TextStyle(fontWeight:FontWeight.bold)),space,Text(p.text),space,TButton('Remove post',icon:Icons.delete_outline,onTap:()=>s.deletePost(p),color:Pal.gold)])),
 if(s.posts.isEmpty)TCard(child:secondary('No posts are waiting for review.'))
 ]);
  }
}

