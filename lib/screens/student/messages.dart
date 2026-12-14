import 'package:flutter/material.dart';
import '../../core/router.dart';
import '../../core/theme.dart';
import '../../data/store.dart';
import '../../widgets/pieces.dart';

class MessagesPage extends StatelessWidget {
  const MessagesPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Messages',subtitle:'Good work starts with a conversation.',tag:'STUDENT / INBOX',children:[
 TCard(child:ListTile(leading:avatar('Northstar Studio'),title:const Text('Northstar Studio'),subtitle:Text(s.chats.last.text,maxLines:1,overflow:TextOverflow.ellipsis),trailing:const Icon(Icons.chevron_right),onTap:()=>Nav.go(context,'chat_conversation'))),
 TCard(color:Pal.lilac,child:secondary('Messages are stored temporarily in this local demo.'))
 ]);
  }
}

