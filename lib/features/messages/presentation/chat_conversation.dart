import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../product/presentation/product_screens.dart';

class ChatConversationPage extends StatefulWidget {
  const ChatConversationPage({super.key});
  @override State<ChatConversationPage> createState() => _ChatConversationPageState();
}
class _ChatConversationPageState extends State<ChatConversationPage> {
  final controller=TextEditingController();
  final form=GlobalKey<FormState>();
  @override void dispose() {controller.dispose();super.dispose();}
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final order=s.applications.where((a)=>(a.applicantId==s.activeChatOtherUid||a.ownerId==s.activeChatOtherUid)&&a.docId!=null).firstOrNull;
    return TPage(title:s.activeChatTitle,subtitle:'Messages are saved to your account',tag:'MESSAGES / CONVERSATION',children:[
 if(order!=null)MilestonesPanel(application:order,otherUid:s.activeChatOtherUid??''),
 if(s.chats.isEmpty)TCard(child:secondary('No messages yet. Say hello to start the conversation.')),
 for(final msg in s.chats)Align(alignment:msg.mine?Alignment.centerRight:Alignment.centerLeft,child:Container(margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(15),constraints:const BoxConstraints(maxWidth:340),decoration:BoxDecoration(color:msg.mine?Pal.lilac:Colors.white,borderRadius:BorderRadius.circular(17)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(msg.text),const SizedBox(height:7),Text(msg.time,style:const TextStyle(fontSize:10,color:Pal.muted))]))),
 TCard(child:Form(key:form,child:Row(children:[Expanded(child:TextFormField(controller:controller,validator:requiredText,decoration:const InputDecoration(hintText:'Write a message…'))),const SizedBox(width:8),IconButton.filled(onPressed:(){if(!form.currentState!.validate())return;s.sendMessage(controller.text.trim());controller.clear();},icon:const Icon(Icons.send))])))
 ]);
  }
}

