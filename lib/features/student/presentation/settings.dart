import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Your settings',subtitle:'Choose how Talaash works for you.',tag:'PREFERENCES / ACCOUNT',children:[
 TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Appearance',style:TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:10),Wrap(spacing:8,children:[for(final option in [('system','System'),('light','Light'),('dark','Dark')])ChoiceChip(label:Text(option.$2),selected:s.themeModeName==option.$1,onSelected:(_)=>s.setThemeMode(option.$1))])])),
 TCard(child:Column(children:[SwitchListTile(title:const Text('Notifications'),subtitle:const Text('Show local notifications'),value:s.notificationsEnabled,onChanged:(v){s.notificationsEnabled=v;s.refresh();}),const Divider(),SwitchListTile(title:const Text('Discoverable profile'),value:s.discoverable,onChanged:(v){s.discoverable=v;s.refresh();}),const Divider(),SwitchListTile(title:const Text('Show only saved feed posts'),subtitle:const Text('Filter your feed to bookmarked posts'),value:s.onlySavedFeed,onChanged:(v){s.onlySavedFeed=v;s.refresh();})])),
 TButton('Saved items',outline:true,onTap:()=>Nav.go(context,'saved_items')),space,const TeamSection(),space,
 TButton('Delete account',outline:true,icon:Icons.delete_outline,onTap:()=>_confirmDelete(context)),space,
 TButton('Sign out',icon:Icons.logout,onTap:() async {await TalaashScope.auth(context).signOut();
  if(!context.mounted)return;
  s.signedIn=false;s.refresh();Nav.replace(context,'welcome');})
 ]);
  }

 Future<void> _confirmDelete(BuildContext context) async {
  final passwordController=TextEditingController();
  final confirmed=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
   title:const Text('Delete account?'),
   content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('This permanently deletes your Talaash account and profile data. This cannot be undone.'),
    const SizedBox(height:14),
    TextField(controller:passwordController,obscureText:true,decoration:const InputDecoration(labelText:'Enter your password to confirm')),
   ]),
   actions:[
    TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
    TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete permanently',style:TextStyle(color:Colors.red))),
   ]));
  if(confirmed!=true||!context.mounted)return;
  final vm=TalaashScope.auth(context);
  final ok=await vm.deleteAccount(passwordController.text);
  if(!context.mounted)return;
  if(ok){toast(context,'Account deleted');Nav.replace(context,'welcome');}
  else{toast(context,vm.error??'Could not delete account. Check your password and try again.');}
 }
}
