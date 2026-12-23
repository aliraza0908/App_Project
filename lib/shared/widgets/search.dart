import 'package:flutter/material.dart';
import '../../data/store.dart';
import '../../core/theme.dart';
import '../search_match.dart';

/// A genuine cross-module search, not a static icon or placeholder page.
class TalaashSearch extends SearchDelegate<void> {
  TalaashSearch(this.store);
  final TalaashStore store;
  @override String get searchFieldLabel=>'Search people, projects, gigs...';
  @override List<Widget> buildActions(BuildContext context)=>[IconButton(tooltip:'Clear search',onPressed:()=>query='',icon:const Icon(Icons.clear))];
  @override Widget buildLeading(BuildContext context)=>IconButton(tooltip:'Back',onPressed:()=>close(context,null),icon:const Icon(Icons.arrow_back));
  @override Widget buildResults(BuildContext context)=>_results(context);
  @override Widget buildSuggestions(BuildContext context)=>_results(context);
  Widget _results(BuildContext context) {
    final q=query.trim().toLowerCase();
    if(q.isEmpty)return const Center(child:Padding(padding:EdgeInsets.all(30),child:Text('Try “Flutter”, “Design”, or “portfolio”.')));
    final people=store.members.where((x)=>!x.blocked&&x.discoverable&&(x.role.isEmpty||x.role=='student')&&matchesAllWords('${x.name} ${x.skill}',q)).toList();
    final gigs=store.gigs.where((x)=>x.ownerId!=store.uid&&matchesAllWords('${x.title} ${x.category} ${x.description}',q)).toList();
    final projects=store.projects.where((x)=>matchesAllWords('${x.title} ${x.category} ${x.description}',q)).toList();
    final posts=store.posts.where((x)=>matchesAllWords('${x.author} ${x.text}',q)).toList();
    void open(String destination,int id) {
      if(destination=='talent_profile')store.activeMemberId=id;
      if(destination=='gig_details')store.activeGigId=id;
      if(destination=='project_details')store.activeProjectId=id;
      if(destination=='post_details')store.activePostId=id;
      final navigator=Navigator.of(context);
      close(context,null);
      navigator.pushNamed('/$destination');
    }
    final items=<Widget>[
      if(people.isNotEmpty)...[const _Header('PEOPLE'),for(final x in people)ListTile(leading:const Icon(Icons.person_outline,color:Pal.purple),title:Text(x.name),subtitle:Text(x.skill),onTap:()=>open('talent_profile',x.id))],
      if(gigs.isNotEmpty)...[const _Header('GIGS'),for(final x in gigs)ListTile(leading:const Icon(Icons.grid_view_outlined,color:Pal.purple),title:Text(x.title),subtitle:Text('PKR ${x.price}'),onTap:()=>open('gig_details',x.id))],
      if(projects.isNotEmpty)...[const _Header('PROJECTS'),for(final x in projects)ListTile(leading:const Icon(Icons.work_outline,color:Pal.purple),title:Text(x.title),subtitle:Text('Budget PKR ${x.budget}'),onTap:()=>open('project_details',x.id))],
      if(posts.isNotEmpty)...[const _Header('POSTS'),for(final x in posts)ListTile(leading:const Icon(Icons.article_outlined,color:Pal.purple),title:Text(x.author),subtitle:Text(x.text,maxLines:1,overflow:TextOverflow.ellipsis),onTap:()=>open('post_details',x.id))]
    ];
    return items.isEmpty?Center(child:Text('No matches for “$query”. Try another keyword.')):ListView(children:items);
  }
}
class _Header extends StatelessWidget {
  const _Header(this.text);final String text;
  @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.fromLTRB(18,22,12,7),child:Text(text,style:const TextStyle(fontWeight:FontWeight.bold,color:Pal.gold,letterSpacing:1.5,fontSize:11)));
}
