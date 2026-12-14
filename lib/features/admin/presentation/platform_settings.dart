import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class PlatformSettingsPage extends StatelessWidget {
  const PlatformSettingsPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Platform controls',subtitle:'Platform configuration for administrators.',tag:'ADMIN / SETTINGS',children:[
 TCard(child:Column(children:[SwitchListTile(title:const Text('Moderation tools'),subtitle:const Text('Enable content review UI'),value:s.moderationEnabled,onChanged:(v){s.moderationEnabled=v;s.refresh();}),const Divider(),SwitchListTile(title:const Text('Hiring workflow'),subtitle:Text('Enable hiring features'),value:s.hiringEnabled,onChanged:(v){s.hiringEnabled=v;s.refresh();}),const Divider(),SwitchListTile(title:const Text('Notifications'),value:s.notificationsEnabled,onChanged:(v){s.notificationsEnabled=v;s.refresh();})])),
 TButton('Return to dashboard',onTap:()=>Nav.go(context,'admin_dashboard')),
 TButton('Sign out',outline:true,icon:Icons.logout,onTap:() async {await TalaashScope.auth(context).signOut();
  if(!context.mounted)return;
  s.signedIn=false;s.refresh();Nav.replace(context,'welcome');})
 ]);
  }
}

