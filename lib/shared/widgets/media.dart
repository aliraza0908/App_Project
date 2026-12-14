import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/theme.dart';

/// Category cover photos (stock) with bundled offline artwork as
/// fallback. User avatars are initials — never stock photos of people.
class TalaashMedia {
  static const Map<String,String> covers = {
    'Development':'https://images.unsplash.com/photo-1498050108023-c5249f4df085?w=960&q=80',
    'Design':'https://images.unsplash.com/photo-1558655146-9f40138edfeb?w=960&q=80',
    'AI & Data':'https://images.unsplash.com/photo-1677442136019-21780ecad995?w=960&q=80',
    'Writing':'https://images.unsplash.com/photo-1455390582262-044cdead277a?w=960&q=80',
    'Marketing':'https://images.unsplash.com/photo-1460925895917-afdab827c52f?w=960&q=80',
  };
  static String fallback(String category) {
    switch(category) {
      case 'Design':return 'assets/images/design.jpg';
      case 'Development':return 'assets/images/development.jpg';
      case 'AI & Data':return 'assets/images/ai.jpg';
      case 'Marketing':return 'assets/images/branding.jpg';
      case 'Writing':return 'assets/images/community.jpg';
      default:return 'assets/images/hero.jpg';
    }
  }
}

class NetworkCover extends StatelessWidget {
  const NetworkCover({super.key, this.category='Development', this.height=150, this.radius=18, this.imageUrl});
  final String category;
  final String? imageUrl;
  final double height,radius;
  @override Widget build(BuildContext context) {
    final placeholder=Image.asset(TalaashMedia.fallback(category),fit:BoxFit.cover,width:double.infinity,height:height);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child:SizedBox(
        width:double.infinity,height:height,
        child:Image.network((imageUrl!=null&&imageUrl!.isNotEmpty)?imageUrl!:(TalaashMedia.covers[category]??TalaashMedia.covers['Development']!),
          fit:BoxFit.cover,
          loadingBuilder:(ctx,child,progress)=>progress==null?child:placeholder,
          errorBuilder:(ctx,error,stack)=>placeholder,
        ),
      ),
    );
  }
}

class Portrait extends StatelessWidget {
  const Portrait(this.name,{super.key,this.radius=22,this.photoUrl});
  final String name;
  final double radius;
  final String? photoUrl;
  @override Widget build(BuildContext context) {
    final fallback=CircleAvatar(
      radius:radius,backgroundColor:Pal.lilac,
      child:Text(name.isEmpty?'?':name[0].toUpperCase(),style:TextStyle(color:Pal.purple,fontWeight:FontWeight.w800,fontSize:radius*.76)),
    );
    if (photoUrl != null && photoUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: radius, backgroundColor: Pal.lilac,
        backgroundImage: NetworkImage(photoUrl!),
        onBackgroundImageError: (_, _) {},
        child: const SizedBox.shrink(),
      );
    }
    return fallback;
  }
}

class SelectedMediaPreview extends StatelessWidget {
  const SelectedMediaPreview({super.key,this.bytes,this.name,this.video=false});
  final Uint8List? bytes;
  final String? name;
  final bool video;
  @override Widget build(BuildContext context) {
    if (name==null) return const SizedBox.shrink();
    return Container(
      margin:const EdgeInsets.symmetric(vertical:12),
      padding:const EdgeInsets.all(10),
      decoration:BoxDecoration(color:Pal.lilac,borderRadius:BorderRadius.circular(17)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        if(bytes!=null&&!video)ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.memory(bytes!,height:180,width:double.infinity,fit:BoxFit.cover)),
        if(video)const Padding(padding:EdgeInsets.symmetric(vertical:20),child:Center(child:Icon(Icons.play_circle_outline,color:Pal.purple,size:56))),
        const SizedBox(height:8),Row(children:[Icon(video?Icons.movie_outlined:Icons.image_outlined,color:Pal.purple),const SizedBox(width:8),Expanded(child:Text(name!,maxLines:1,overflow:TextOverflow.ellipsis))]),
      ]),
    );
  }
}
