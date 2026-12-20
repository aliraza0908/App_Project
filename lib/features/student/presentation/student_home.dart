import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class StudentHomePage extends StatelessWidget {
  const StudentHomePage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Good to see you, ${s.name}.',subtitle:'A little more possible, every day.',tag:'STUDENT / HOME',children:[
 HeroBanner(heading:'Your next opportunity starts right here.',caption:'Put your skills to work and meet people who appreciate them.',cta:'Explore projects',onTap:()=>Nav.go(context,'discover_gigs')),
 if(s.posts.where((p)=>p.author==s.name).isNotEmpty||s.portfolio.isNotEmpty)Row(children:[
  if(s.posts.where((p)=>p.author==s.name).isNotEmpty)StatTile('${s.posts.where((p)=>p.author==s.name).length}','Your posts',icon:Icons.article_outlined),
  if(s.posts.where((p)=>p.author==s.name).isNotEmpty&&s.portfolio.isNotEmpty)const SizedBox(width:8),
  if(s.portfolio.isNotEmpty)StatTile('${s.portfolio.length}','Portfolio',icon:Icons.folder_open),
 ]),
 TCard(child:Column(children:[ListTile(contentPadding:EdgeInsets.zero,leading:avatar(s.name),title:const Text('What have you been working on?'),subtitle:const Text('Share an update with your network'),trailing:const Icon(Icons.add),onTap:()=>Nav.go(context,'create_post')),const Divider(),Wrap(spacing:12,children:[TextButton.icon(onPressed:()=>Nav.go(context,'create_post'),icon:const Icon(Icons.image_outlined),label:const Text('Photo')),TextButton.icon(onPressed:()=>Nav.go(context,'create_post'),icon:const Icon(Icons.videocam_outlined),label:const Text('Video')),TextButton.icon(onPressed:()=>Nav.go(context,'add_portfolio_project'),icon:const Icon(Icons.folder_outlined),label:const Text('Project'))])])),
 sectionHeader('Community feed','See all',()=>Nav.go(context,'explore_feed')),
 for(final p in s.posts.where((p)=>!s.onlySavedFeed||p.saved).take(2))postTile(context,p),
 sectionHeader('Recommended gigs','View gigs',()=>Nav.go(context,'discover_gigs')),
 for(final g in s.gigs.take(2))gigTile(context,g)
]);
  }
}

