import 'package:flutter/material.dart';
import '../../core/router.dart';
import '../../data/store.dart';
import '../../widgets/pieces.dart';

class ClientMessagesPage extends StatelessWidget {
  const ClientMessagesPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Client messages',subtitle:'Keep your hiring conversations organized.',tag:'CLIENT / INBOX',children:[
 TCard(child:ListTile(leading:avatar('Ayesha'),title:const Text('Ayesha Khan'),subtitle:Text(s.chats.last.text,maxLines:1),trailing:const Icon(Icons.chevron_right),onTap:()=>Nav.go(context,'chat_conversation'))),
 TButton('Open hiring workspace',outline:true,onTap:()=>Nav.go(context,'hiring_workspace'))
 ]);
  }
}

