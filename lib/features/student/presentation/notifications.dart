import 'package:flutter/material.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Notifications',subtitle:'Recent activity in your Talaash space.',tag:'UPDATES / ACTIVITY',children:[
 for(final alert in s.alerts)TCard(child:ListTile(leading:const Icon(Icons.notifications_active_outlined,color:Pal.olive),title:Text(alert),subtitle:const Text('Talaash activity'))),
 if(s.alerts.isEmpty)TCard(child:secondary('You are all caught up!')),
 TButton('Mark all as read',onTap:s.markAlertsRead,icon:Icons.done_all)
 ]);
  }
}

