import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/router.dart';
import '../../data/store.dart';
import 'media.dart';
import 'search.dart';

const space = SizedBox(height:16);
Widget smallLabel(String value) => Padding(padding:const EdgeInsets.only(bottom:9),child:Text(value.toUpperCase(),style:const TextStyle(fontSize:11,fontWeight:FontWeight.w600,color:Pal.gold,letterSpacing:2.1)));
Widget tTitle(String value,{double size=22})=>Text(value,style:TextStyle(fontSize:size,fontWeight:FontWeight.w700,letterSpacing:-.7));
Widget secondary(String value)=>Builder(builder:(ctx)=>Text(value,style:TextStyle(fontSize:14,color:ctx.mutedColor,height:1.5)));
void toast(BuildContext ctx,String message){ScaffoldMessenger.of(ctx).hideCurrentSnackBar();ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(message),behavior:SnackBarBehavior.floating));}
class TCard extends StatelessWidget { const TCard({super.key,required this.child,this.color=Pal.card,this.padding=18});final Widget child;final Color color;final double padding;
 @override Widget build(BuildContext ctx)=>Container(margin:const EdgeInsets.only(bottom:14),padding:EdgeInsets.all(padding),decoration:BoxDecoration(color:color==Pal.card?ctx.surfaceColor:(color==Pal.lilac?ctx.lilacColor:color),borderRadius:BorderRadius.circular(23),border:Border.all(color:ctx.lineColor)),child:child);
}
class TButton extends StatelessWidget {const TButton(this.text,{super.key,required this.onTap,this.icon,this.outline=false,this.color=Pal.purple});final String text;final VoidCallback onTap;final IconData? icon;final bool outline;final Color color;
 @override Widget build(BuildContext ctx)=>FilledButton.icon(onPressed:onTap,style:FilledButton.styleFrom(backgroundColor:outline?ctx.surfaceColor:color,foregroundColor:outline?ctx.inkColor:Colors.white,padding:const EdgeInsets.symmetric(vertical:15,horizontal:19),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15),side:outline?BorderSide(color:ctx.lineColor):BorderSide.none)),icon:Icon(icon??Icons.arrow_forward_rounded,size:18),label:Text(text,style:const TextStyle(fontWeight:FontWeight.w600)));
}
class TInput extends StatelessWidget {const TInput(this.label,{super.key,this.controller,this.validator,this.keyboardType,this.maxLines=1,this.obscure=false,this.hint});final String label;final TextEditingController? controller;final FormFieldValidator<String>? validator;final TextInputType? keyboardType;final int maxLines;final bool obscure;final String? hint;
 @override Widget build(BuildContext ctx)=>Padding(padding:const EdgeInsets.only(bottom:14),child:TextFormField(controller:controller,validator:validator,keyboardType:keyboardType,maxLines:maxLines,obscureText:obscure,decoration:InputDecoration(labelText:label,hintText:hint)));
}
String? requiredText(String? s)=>s==null||s.trim().isEmpty?'This field is required':null;
String? positivePrice(String? s){final value=int.tryParse((s??'').trim());return value==null||value<=0?'Enter an amount greater than 0':null;}
class TPage extends StatelessWidget {
  const TPage({
    super.key, required this.title, required this.children,
    this.subtitle = '', this.tag = 'TALAASH / EXPLORE',
    this.actions = const [], this.nav = true, this.hero = true,
  });

  final String title, subtitle, tag;
  final List<Widget> children, actions;
  final bool nav, hero;

  @override
  Widget build(BuildContext context) {
    final store = TalaashScope.of(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 66,
        title: Row(children: [
          Container(
            width: 34, height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Pal.purple, borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(Icons.auto_awesome, color: Colors.white, size: 19),
          ),
          const SizedBox(width: 9),
          const Text('talaash', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, letterSpacing: -.6)),
        ]),
        actions: [
          ...actions,
          IconButton(tooltip:'Search across Talaash',onPressed:()=>showSearch(context:context,delegate:TalaashSearch(store)),icon:const Icon(Icons.search_rounded)),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => Nav.go(context, 'notifications'),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          Builder(builder:(menuContext)=>IconButton(tooltip:'Account menu',onPressed:()=>Scaffold.of(menuContext).openDrawer(),icon:avatar(store.name.isEmpty?'Talaash':store.name,radius:17,photoUrl:store.photoUrl.isEmpty?null:store.photoUrl))),
          const SizedBox(width: 6),
        ],
      ),
      drawer: _accountDrawer(context, store),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 17, 20, 36),
              children: [
                if (hero) ...[
                  smallLabel(tag),
                  Text(title, style: Theme.of(context).textTheme.headlineLarge),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    secondary(subtitle),
                  ],
                  const SizedBox(height: 25),
                ],
                ...children,
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: nav && store.signedIn
          ? SafeArea(
              top: false,
              child: Container(
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  border: Border(top: BorderSide(color: context.lineColor)),
                ),
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (final item in _tabs(store.role))
                      Expanded(
                        child: InkWell(
                          onTap: () => Nav.replace(context, item.$2),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(item.$3, color: Pal.purple, size: 23),
                                const SizedBox(height: 2),
                                Text(item.$1, style: TextStyle(fontSize: 10, color: context.mutedColor)),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            )
          : null,
    );
  }


  Widget _accountDrawer(BuildContext context, TalaashStore store) {
    final roleLabel = store.role == 'client' ? 'Client' : store.role == 'admin' ? 'Admin' : 'Student';
    final items = <(IconData, String, String)>[
      if (store.role == 'client') (Icons.person_outline, 'My profile', 'client_profile')
      else if (store.role == 'admin') (Icons.dashboard_outlined, 'Dashboard', 'admin_dashboard')
      else (Icons.person_outline, 'My profile', 'my_profile'),
      if (store.role == 'student') ...[
        (Icons.work_outline, 'My gigs', 'my_gigs'),
        (Icons.assignment_outlined, 'My applications', 'my_applications'),
        (Icons.folder_outlined, 'Portfolio', 'portfolio'),
        (Icons.bookmark_border, 'Saved items', 'saved_items'),
      ],
      if (store.role == 'client') ...[
        (Icons.work_outline, 'My projects', 'my_projects'),
        (Icons.assignment_outlined, 'Applications received', 'applications_received'),
        (Icons.payments_outlined, 'Payments', 'payments_overview'),
      ],
      if (store.role == 'admin') ...[
        (Icons.people_outline, 'Users', 'users_management'),
        (Icons.flag_outlined, 'Reports', 'reports_center'),
        (Icons.verified_outlined, 'Payment verification', 'payment_verification'),
      ],
      (Icons.notifications_none_rounded, 'Notifications', 'notifications'),
      (Icons.settings_outlined, 'Settings', store.role == 'admin' ? 'platform_settings' : 'settings'),
    ];
    return Drawer(
      child: SafeArea(
        child: ListView(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            child: Row(children: [
              avatar(store.name.isEmpty ? 'Talaash' : store.name, radius: 26,
                  photoUrl: store.photoUrl.isEmpty ? null : store.photoUrl),
              const SizedBox(width: 13),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(store.name.isEmpty ? 'Talaash user' : store.name,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                if (store.email.isNotEmpty)
                  Text(store.email, style: TextStyle(fontSize: 13, color: context.mutedColor)),
                const SizedBox(height: 4),
                Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: context.lilacColor, borderRadius: BorderRadius.circular(10)), child: Text(roleLabel, style: const TextStyle(fontSize: 11, color: Pal.purple, fontWeight: FontWeight.w600))),
              ])),
            ]),
          ),
          const Divider(),
          for (final item in items)
            ListTile(
              leading: Icon(item.$1, color: Pal.purple),
              title: Text(item.$2),
              onTap: () { Navigator.pop(context); Nav.go(context, item.$3); },
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            title: const Text('Sign out'),
            onTap: () async {
              Navigator.pop(context);
              await TalaashScope.auth(context).signOut();
              store.signedIn = false; store.refresh();
              if (context.mounted) Nav.replace(context, 'welcome');
            },
          ),
        ]),
      ),
    );
  }

  List<(String, String, IconData)> _tabs(String role) {
    if (role == 'admin') {
      return [
        ('Home', 'admin_dashboard', Icons.dashboard_outlined),
        ('Users', 'users_management', Icons.people_outline),
        ('Reports', 'reports_center', Icons.flag_outlined),
        ('Settings', 'platform_settings', Icons.settings_outlined),
      ];
    }
    if (role == 'client') {
      return [
        ('Home', 'client_home', Icons.home_outlined),
        ('Projects', 'my_projects', Icons.work_outline),
        ('Talent', 'talent_search', Icons.search),
        ('Chat', 'client_messages', Icons.chat_bubble_outline),
      ];
    }
    return [
      ('Feed', 'student_home', Icons.home_outlined),
      ('Projects', 'my_projects', Icons.work_outline),
      ('Gigs', 'discover_gigs', Icons.grid_view_outlined),
      ('Network', 'people_discovery', Icons.people_outline),
      ('Messages', 'messages', Icons.chat_bubble_outline),
    ];
  }
}
class StatTile extends StatelessWidget {const StatTile(this.value,this.label,{super.key,this.icon=Icons.auto_graph});final String value,label;final IconData icon; @override Widget build(BuildContext ctx)=>Expanded(child:TCard(color:Pal.lilac,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:Pal.purple),const SizedBox(height:10),tTitle(value),secondary(label)])));}
class HeroBanner extends StatelessWidget {
  const HeroBanner({super.key,required this.heading,required this.caption,required this.cta,required this.onTap});
  final String heading,caption,cta;final VoidCallback onTap;
  @override Widget build(BuildContext ctx)=>TweenAnimationBuilder<double>(
    tween:Tween(begin:0.0,end:1.0),duration:const Duration(milliseconds:580),curve:Curves.easeOutCubic,
    builder:(context,value,child)=>Opacity(opacity:value,child:Transform.translate(offset:Offset(0,(1-value)*16),child:child)),
    child:Container(margin:const EdgeInsets.only(bottom:22),height:286,clipBehavior:Clip.antiAlias,
      decoration:BoxDecoration(borderRadius:BorderRadius.circular(26),color:Pal.purple),
      child:Stack(fit:StackFit.expand,children:[
        Image.asset('assets/images/hero.jpg',fit:BoxFit.cover),
        const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(colors:[Color(0xE833243C),Color(0x8E48324B),Color(0x003B2B41)],stops:[0,.62,1]))),
        Padding(padding:const EdgeInsets.all(22),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          const Text('A NEW DAY. NEW POSSIBILITIES.',style:TextStyle(fontSize:10,color:Color(0xFFDEC7DB),letterSpacing:2.2,fontWeight:FontWeight.bold)),
          SizedBox(width:255,child:Text(heading,maxLines:3,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:27,fontWeight:FontWeight.w700,height:1.15,letterSpacing:-.5))),
          SizedBox(width:255,child:Text(caption,maxLines:3,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Color(0xFFF2E8F5),height:1.35,fontSize:13))),
          Align(alignment:Alignment.centerLeft,child:TButton(cta,onTap:onTap,color:const Color(0xFF806989),icon:Icons.arrow_outward_rounded)),
        ])),
      ]),
    ),
  );
}
Widget sectionHeader(String value,[String? action,VoidCallback? onTap])=>Padding(padding:const EdgeInsets.only(top:7,bottom:14),child:Row(children:[Expanded(child:tTitle(value,size:20)),if(action!=null)TextButton(onPressed:onTap,child:Text(action))]));
Widget tag(String label)=>Builder(builder:(ctx)=>Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),decoration:BoxDecoration(color:ctx.lilacColor,borderRadius:BorderRadius.circular(10)),child:Text(label,style:TextStyle(fontSize:11,color:ctx.isDark?Pal.darkInk:Pal.purple,fontWeight:FontWeight.w600))));
Widget avatar(String name,{double radius=23,String? photoUrl})=>Portrait(name,radius:radius,photoUrl:photoUrl);
Widget categoryChips(BuildContext ctx,{String? selected}) {final s=TalaashScope.of(ctx);return Wrap(spacing:7,runSpacing:6,children:[for(final v in ['All','Development','Design','AI & Data','Writing','Marketing'])ChoiceChip(label:Text(v),selected:(selected??s.category)==v,onSelected:(_){s.category=v;s.refresh();})]);}
Widget postTile(BuildContext ctx,TPost p){
 final s=TalaashScope.of(ctx);
 return TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Row(children:[avatar(p.author),const SizedBox(width:11),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(p.author,style:const TextStyle(fontWeight:FontWeight.bold)),secondary(p.kind)])),
     PopupMenuButton<String>(onSelected:(v){if(v=='remove'){s.deletePost(p);}else{s.togglePostSave(p);}},itemBuilder:(_)=>[PopupMenuItem(value:'save',child:Text(p.saved?'Unsave':'Save')),if(p.author==s.name)const PopupMenuItem(value:'remove',child:Text('Delete'))])]),
   const SizedBox(height:15),Text(p.text,style:const TextStyle(fontSize:16,height:1.5)),
   if(p.mediaUrl!=null&&p.mediaUrl!.isNotEmpty)...[const SizedBox(height:12),ClipRRect(borderRadius:BorderRadius.circular(14),child:Image.network(p.mediaUrl!,fit:BoxFit.cover,width:double.infinity,height:200,errorBuilder:(_,_,_)=>const SizedBox.shrink()))]
   else if(p.mediaBytes!=null)...[const SizedBox(height:12),ClipRRect(borderRadius:BorderRadius.circular(14),child:Image.memory(p.mediaBytes!,fit:BoxFit.cover,width:double.infinity,height:200))]
   else if(p.kind=='Photo'||p.kind=='Project')...[const SizedBox(height:12),const NetworkCover(category:'Design',height:165)],
   if(p.kind=='Video'&&p.mediaName!=null)...[const SizedBox(height:10),Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:ctx.lilacColor,borderRadius:BorderRadius.circular(14)),child:Row(children:[const Icon(Icons.movie_creation_outlined,color:Pal.purple),const SizedBox(width:10),Expanded(child:Text(p.mediaName!))]))],
   const SizedBox(height:13),Wrap(spacing:6,children:[
     TextButton.icon(onPressed:()=>s.toggleLike(p),icon:Icon(p.liked?Icons.favorite:Icons.favorite_border,size:19,color:p.liked?Colors.redAccent:Pal.muted),label:Text('${p.likes} Likes')),
     TextButton.icon(onPressed:(){s.activePostId=p.id;Nav.go(ctx,'post_details');},icon:const Icon(Icons.mode_comment_outlined,size:19),label:Text('${p.comments.length} Comments')),
     IconButton(tooltip:'Bookmark',onPressed:()=>s.togglePostSave(p),icon:Icon(p.saved?Icons.bookmark:Icons.bookmark_border)),
   ]),
 ]));
}
Widget gigTile(BuildContext ctx,TGig g){
 final s=TalaashScope.of(ctx);
 return TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   NetworkCover(category:g.category,height:138,imageUrl:g.imageUrl),const SizedBox(height:13),
   Row(children:[tag(g.category),const Spacer(),Text('PKR ${g.price}',style:const TextStyle(fontWeight:FontWeight.w800,color:Pal.purple))]),
   const SizedBox(height:12),tTitle(g.title,size:19),const SizedBox(height:6),secondary(g.description),const SizedBox(height:13),
   Row(children:[avatar(g.owner,radius:16),const SizedBox(width:8),Expanded(child:Text(g.owner)),
     IconButton(tooltip:'Save gig',onPressed:(){g.saved=!g.saved;s.refresh();},icon:Icon(g.saved?Icons.bookmark:Icons.bookmark_border)),
     TButton('View',onTap:(){s.activeGigId=g.id;Nav.go(ctx,'gig_details');},icon:Icons.arrow_forward)])]));
}
Widget projectTile(BuildContext ctx,TProject p){
 final s=TalaashScope.of(ctx);
 return TCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Row(children:[tag(p.category),const Spacer(),tag(p.status)]),const SizedBox(height:12),
   tTitle(p.title,size:19),const SizedBox(height:6),secondary(p.description),const SizedBox(height:12),
   Row(children:[Expanded(child:Text('PKR ${p.budget}',style:const TextStyle(color:Pal.purple,fontWeight:FontWeight.bold))),
     IconButton(tooltip:'Save project',onPressed:()=>s.toggleProjectSave(p),icon:Icon(s.savedProjects.contains(p.id)?Icons.bookmark:Icons.bookmark_outline)),
     TButton('Details',onTap:(){s.activeProjectId=p.id;Nav.go(ctx,'project_details');},icon:Icons.chevron_right)])]));
}
Widget memberTile(BuildContext ctx,TMember m){final s=TalaashScope.of(ctx);return TCard(child:Row(children:[avatar(m.name,photoUrl:m.photoUrl),const SizedBox(width:13),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(m.name,style:const TextStyle(fontWeight:FontWeight.bold)),secondary('${m.skill} · Semester ${m.semester}'),if(m.ratingCount>0)Row(children:[ratingStars(m.ratingAverage,size:15),const SizedBox(width:6),Text('${m.ratingAverage.toStringAsFixed(1)} (${m.ratingCount})',style:const TextStyle(fontSize:12))]),Text('From PKR ${m.rate}',style:const TextStyle(fontSize:12,color:Pal.gold))])),IconButton(onPressed:(){s.activeMemberId=m.id;Nav.go(ctx,'talent_profile');},icon:const Icon(Icons.chevron_right))]));}

/// Profile completeness progress card; tap goes to Edit Profile.
class ProfileCompletenessCard extends StatelessWidget {
  const ProfileCompletenessCard({super.key, required this.percent, required this.onTap});
  final int percent;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    if (percent >= 100) return const SizedBox.shrink();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(23),
      child: TCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.person_outline_rounded, color: Pal.purple),
          const SizedBox(width: 10),
          Expanded(child: tTitle('Profile $percent% complete', size: 17)),
          const Icon(Icons.chevron_right),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: percent / 100, minHeight: 9,
            backgroundColor: context.lilacColor, color: Pal.olive,
          ),
        ),
        const SizedBox(height: 10),
        secondary('Add a photo, about, skills and portfolio work so clients can trust and hire you.'),
      ])),
    );
  }
}

/// Star row for ratings (average may be fractional).
Widget ratingStars(double average, {double size = 18}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            average >= i ? Icons.star_rounded : (average >= i - 0.5 ? Icons.star_half_rounded : Icons.star_border_rounded),
            size: size, color: const Color(0xFFE3A008),
          ),
      ],
    );

/// "The people behind Talaash" — same team photos and copy as
/// talaash.microx.tech. Responsive: 3 columns on wide screens,
/// horizontal cards on phones.
class TeamSection extends StatelessWidget {
  const TeamSection({super.key});
  static const _team = [
    ('assets/team/ch-aliraza.png', 'Ali Raza', 'CEO'),
    ('assets/team/maheen-noor.png', 'Maheen Noor', 'Co-Founder'),
    ('assets/team/amta-hafeez.png', 'Amta Hafeez', 'Co-Founder'),
  ];
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      smallLabel('THE PEOPLE BEHIND TALAASH'),
      tTitle('Small team. Big belief.', size: 24),
      const SizedBox(height: 16),
      LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth > 560;
        final cardWidth = wide ? (constraints.maxWidth - 24) / 3 : 150.0;
        final cards = [
          for (final member in _team)
            SizedBox(
              width: cardWidth,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: Image.asset(member.$1, fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(color: Pal.lilac)),
                  ),
                ),
                const SizedBox(height: 10),
                Text(member.$2, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                secondary(member.$3),
              ]),
            ),
        ];
        if (wide) {
          return Row(crossAxisAlignment: CrossAxisAlignment.start,
              children: [cards[0], const SizedBox(width: 12), cards[1], const SizedBox(width: 12), cards[2]]);
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start,
              children: [cards[0], const SizedBox(width: 12), cards[1], const SizedBox(width: 12), cards[2]]),
        );
      }),
    ]);
  }
}
