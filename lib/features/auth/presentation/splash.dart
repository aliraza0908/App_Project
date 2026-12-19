import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';

/// Splash + auth gate: a signed-in user goes straight to their home
/// (session persists via Firebase Auth); everyone else sees Welcome.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override State<SplashPage> createState()=>_SplashPageState();
}
class _SplashPageState extends State<SplashPage> {
  Timer? _timer;
  @override void initState(){
    super.initState();
    _timer=Timer(const Duration(milliseconds:1400),(){
      if(!mounted)return;
      final s=TalaashScope.of(context);
      if(!s.onboardingSeen){
        Nav.replace(context,'onboarding');
      }else if(s.signedIn){
        Nav.replace(context,s.role=='client'?'client_home':s.role=='admin'?'admin_dashboard':'student_home');
      }else{
        Nav.replace(context,'welcome');
      }
    });
  }
  @override void dispose(){_timer?.cancel();super.dispose();}
  @override Widget build(BuildContext context) {
    return TPage(title:'Find your next opportunity.',subtitle:'A better start for emerging talent.',tag:'TALAASH / WELCOME',nav:false,children:[
  const Center(child:Padding(padding:EdgeInsets.symmetric(vertical:26),child:TalaashLogo(size:104))),
  HeroBanner(heading:'Your skills deserve to be discovered.',caption:'A student-first community for sharing work, finding projects and building connections.',cta:'Get started',onTap:()=>Nav.go(context,'welcome')),
  const Center(child:Padding(padding:EdgeInsets.only(top:18),child:CircularProgressIndicator())),
]);
  }
}
