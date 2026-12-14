import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

class ClientMessagesPage extends StatelessWidget {
  const ClientMessagesPage({super.key});
  @override Widget build(BuildContext context) {
    final vm=TalaashScope.messages(context);
    final s=TalaashScope.of(context);
    return TPage(title:'Client messages',subtitle:'Keep your hiring conversations organized.',tag:'CLIENT / INBOX',children:[
 for(final thread in vm.threads)TCard(child:ListTile(leading:avatar(thread.otherName),title:Text(thread.otherName),subtitle:Text(thread.lastMessage.isEmpty?'Start the conversation':thread.lastMessage,maxLines:1,overflow:TextOverflow.ellipsis),trailing:const Icon(Icons.chevron_right),onTap:(){vm.openThread(thread);Nav.go(context,'chat_conversation');})),
 if(s.loading&&vm.threads.isEmpty)const SkeletonList(count:2),if(!s.loading&&vm.threads.isEmpty)EmptyState(icon:Icons.chat_bubble_outline_rounded,title:'No conversations yet',message:'Message a student from their talent profile to start.',ctaLabel:'Search talent',onCta:()=>Nav.go(context,'talent_search')),
 TButton('Open hiring workspace',outline:true,onTap:()=>Nav.go(context,'hiring_workspace'))
 ]);}
}
