import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class PeopleDiscoveryPage extends StatelessWidget {
  const PeopleDiscoveryPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Meet emerging talent',subtitle:'Discover students who share your interests.',tag:'NETWORK / PEOPLE',children:[
 TCard(child:TextField(decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Search by name or skills'),onChanged:(v){s.search=v;s.refresh();})),
 for(final m in s.members.where((m)=>!m.blocked&&(s.search.trim().isEmpty||'${m.name} ${m.skill}'.toLowerCase().contains(s.search.toLowerCase()))))
 TCard(child:Row(children:[avatar(m.name),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(m.name,style:const TextStyle(fontWeight:FontWeight.bold)),secondary('${m.skill} · Semester ${m.semester}')])),TextButton(onPressed:()=>s.toggleConnection(m),child:Text(m.connected?'Connected':'Connect'))])),
 if(s.loading&&s.members.isEmpty)const SkeletonList(),if(!s.loading&&s.members.isEmpty)const EmptyState(icon:Icons.people_outline,title:'No other members yet',message:'Invite classmates to join Talaash and grow your network.'),
 TButton('View my connections',onTap:()=>Nav.go(context,'connections'))
 ]);
  }
}

