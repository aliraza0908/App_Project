import 'package:flutter/material.dart';
class Pal {
 static const bg=Color(0xFFF7F5EF), ink=Color(0xFF26302B), muted=Color(0xFF777E79), purple=Color(0xFF513A58), lilac=Color(0xFFE9E3F1), olive=Color(0xFF82996A), gold=Color(0xFF856B50), line=Color(0xFFE7E4DB), card=Color(0xFFFFFFFF);
 static ThemeData get theme => ThemeData(
   useMaterial3:true, scaffoldBackgroundColor:bg, fontFamily:'Roboto',
   colorScheme:ColorScheme.fromSeed(seedColor:purple,brightness:Brightness.light,surface:bg),
   appBarTheme:const AppBarThemeData(backgroundColor:bg,foregroundColor:ink,elevation:0,scrolledUnderElevation:0),
   textTheme:const TextTheme(headlineLarge:TextStyle(fontSize:32,fontWeight:FontWeight.w700,color:ink,letterSpacing:-1.1),headlineMedium:TextStyle(fontSize:26,fontWeight:FontWeight.w700,color:ink,letterSpacing:-.7),titleLarge:TextStyle(fontSize:20,fontWeight:FontWeight.w700,color:ink),bodyMedium:TextStyle(color:ink,fontSize:14),bodyLarge:TextStyle(color:ink,fontSize:16)),
   inputDecorationTheme:InputDecorationThemeData(filled:true,fillColor:const Color(0xFFF0EFF3),border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide.none),contentPadding:const EdgeInsets.all(16)),
   chipTheme:ChipThemeData(backgroundColor:Colors.white,selectedColor:const Color(0xFFE4EBD9),labelStyle:const TextStyle(color:ink),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(13),side:const BorderSide(color:line))),
 );
}
