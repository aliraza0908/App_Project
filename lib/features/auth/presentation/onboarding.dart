import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Make it yours.',subtitle:'Your experience is ready. Explore opportunities and start building.',tag:'GETTING STARTED',nav:false,children:[
 HeroBanner(heading:'Welcome, ${s.name}!',caption:'Explore the community. Every successful project begins with a conversation.',cta:'Open dashboard',onTap:(){s.signedIn=true;s.refresh();Nav.replace(context,s.role=='client'?'client_home':s.role=='admin'?'admin_dashboard':'student_home');}),
 TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[tTitle('Three easy steps'),space,secondary('1. Complete your profile'),space,secondary('2. Discover people and opportunities'),space,secondary('3. Start a conversation')]))
]);
  }
}

