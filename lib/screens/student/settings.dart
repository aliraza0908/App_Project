import 'package:flutter/material.dart';
import '../../core/router.dart';
import '../../data/auth_repository.dart';
import '../../data/store.dart';
import '../../widgets/pieces.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Your settings',subtitle:'Choose how Talaash works for you.',tag:'PREFERENCES / ACCOUNT',children:[
 TCard(child:Column(children:[SwitchListTile(title:const Text('Notifications'),subtitle:const Text('Show local notifications'),value:s.notificationsEnabled,onChanged:(v){s.notificationsEnabled=v;s.refresh();}),const Divider(),SwitchListTile(title:const Text('Discoverable profile'),value:s.discoverable,onChanged:(v){s.discoverable=v;s.refresh();}),const Divider(),SwitchListTile(title:const Text('Show only saved feed posts'),subtitle:const Text('Filter your feed to bookmarked posts'),value:s.onlySavedFeed,onChanged:(v){s.onlySavedFeed=v;s.refresh();})])),
 TButton('Saved items',outline:true,onTap:()=>Nav.go(context,'saved_items')),space,
 TButton('Sign out',icon:Icons.logout,onTap:() async {try{await AuthRepository().signOut();}catch(_){}
  if(!context.mounted)return;
  s.signedIn=false;s.refresh();Nav.replace(context,'welcome');})
 ]);
  }
}

