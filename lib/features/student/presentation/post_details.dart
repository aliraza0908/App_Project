import 'package:flutter/material.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class PostDetailsPage extends StatefulWidget {
  const PostDetailsPage({super.key});
  @override State<PostDetailsPage> createState() => _PostDetailsPageState();
}
class _PostDetailsPageState extends State<PostDetailsPage> {
  final controller=TextEditingController();
  final form=GlobalKey<FormState>();
  @override void dispose() {controller.dispose();super.dispose();}
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final p=s.post(s.activePostId);if(p==null)return const TPage(title:'Post unavailable',children:[]);
 return TPage(title:'Post conversation',subtitle:'Join the discussion and exchange ideas.',tag:'COMMUNITY / POST',children:[
 postTile(context,p),sectionHeader('Comments · ${p.comments.length}'),
 if(p.comments.isEmpty)TCard(child:secondary('No comments yet. Start the conversation.')),
 for(final comment in p.comments)TCard(child:Row(children:[avatar(s.name,radius:17),const SizedBox(width:10),Expanded(child:Text(comment))])),
 TCard(child:Form(key:form,child:Column(children:[TInput('Write a thoughtful comment',controller:controller,validator:requiredText,maxLines:2),SizedBox(width:double.infinity,child:TButton('Publish comment',onTap:(){if(!form.currentState!.validate())return;s.comment(p,controller.text.trim());controller.clear();toast(context,'Comment published locally');}))])))
 ]);
  }
}

