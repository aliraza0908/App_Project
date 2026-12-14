import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});
  @override Widget build(BuildContext context) {
    final s=TalaashScope.of(context);
    return TPage(title:'Find your next opportunity.',subtitle:'A better start for emerging talent.',tag:'TALAASH / WELCOME',nav:false,children:[
  HeroBanner(heading:'Your skills deserve to be discovered.',caption:'A student-first community for sharing work, finding projects and building connections.',cta:'Get started',onTap:()=>Nav.go(context,'welcome')),
  TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[tTitle('Built for possibility.'),space,secondary('Discover • Create • Connect • Grow'),space,TButton('Explore Talaash',outline:true,onTap:()=>Nav.go(context,'welcome'),icon:Icons.explore_outlined)]))
]);
  }
}

