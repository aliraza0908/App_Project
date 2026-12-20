import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class ApplyToGigPage extends StatefulWidget {
  const ApplyToGigPage({super.key});
  @override State<ApplyToGigPage> createState() => _ApplyToGigPageState();
}
class _ApplyToGigPageState extends State<ApplyToGigPage> {
  final controller=TextEditingController();
  final form=GlobalKey<FormState>();
  @override void dispose() {controller.dispose();super.dispose();}
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    final forProject=s.applyProjectMode;
    final g=s.gig(s.activeGigId);
    final p=s.project(s.activeProjectId);
    if(forProject&&p==null)return const TPage(title:'Project not found',children:[]);
    if(!forProject&&g==null)return const TPage(title:'Gig not found',children:[]);
    final title=forProject?p!.title:g!.title;
    final pkg=forProject?null:g!.packages.where((x)=>x.name==s.selectedGigPackage).firstOrNull;
    return TPage(title:'Apply to $title',subtitle:'Explain your fit and your proposed approach.',tag:'APPLICATION / NEW',children:[
      TCard(child:Form(key:form,child:Column(children:[
        if(pkg!=null)...[secondary('Package: ${pkg.name} · PKR ${pkg.price} · ${pkg.deliveryDays} days delivery'),const SizedBox(height:12)],
        TInput('Your proposal',controller:controller,maxLines:5,validator:requiredText),
        SizedBox(width:double.infinity,child:TButton('Submit application',onTap:()async{
          if(!form.currentState!.validate())return;
          final ok=forProject?await s.apply(p!,controller.text.trim()):await s.applyToGig(g!,controller.text.trim(),package:pkg);
          if(!context.mounted)return;
          if(ok){toast(context,'Application submitted');Nav.replace(context,'my_applications');}
          else{toast(context,s.lastWriteError??'Application could not be submitted. You may have already applied.');}
        }))
      ]))),TCard(color:Pal.lilac,child:secondary('Your application is sent to the owner and saved in My Applications.'))
    ]);
  }
}

