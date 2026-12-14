import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class ClientMessagesPage extends StatelessWidget {
  const ClientMessagesPage({super.key});
  @override Widget build(BuildContext context) {
    final vm=TalaashScope.messages(context);
    return TPage(title:'Client messages',subtitle:'Keep your hiring conversations organized.',tag:'CLIENT / INBOX',children:[
 for(final thread in vm.threads)TCard(child:ListTile(leading:avatar(thread.otherName),title:Text(thread.otherName),subtitle:Text(thread.lastMessage.isEmpty?'Start the conversation':thread.lastMessage,maxLines:1,overflow:TextOverflow.ellipsis),trailing:const Icon(Icons.chevron_right),onTap:(){vm.openThread(thread);Nav.go(context,'chat_conversation');})),
 if(vm.threads.isEmpty)TCard(child:secondary('No conversations yet. Message a student from their talent profile.')),
 TButton('Open hiring workspace',outline:true,onTap:()=>Nav.go(context,'hiring_workspace'))
 ]);}
}
