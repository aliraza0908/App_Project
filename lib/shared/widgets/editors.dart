import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'media.dart';
import '../../data/store.dart';
import 'pieces.dart';
import '../../core/router.dart';
import '../../core/theme.dart';
import '../../core/config/access_config.dart';

class EntryEditor extends StatefulWidget {
  const EntryEditor({super.key,required this.mode});final String mode;
  @override State<EntryEditor> createState()=>_EntryEditorState();
}
class _EntryEditorState extends State<EntryEditor> {
  final keyForm=GlobalKey<FormState>();
  final a=TextEditingController(), b=TextEditingController(), c=TextEditingController(), d=TextEditingController();
  String category='Development';bool initialized=false;String kind='Update';
  Uint8List? mediaBytes;
  String? mediaName;
  bool uploading=false;
  double uploadProgress=0;
  final ImagePicker picker=ImagePicker();
  Future<void> pickMedia(String type) async {
    try {
      final XFile? file=type=='Video'
          ? await picker.pickVideo(source:ImageSource.gallery,maxDuration:const Duration(minutes:3))
          : await picker.pickImage(source:ImageSource.gallery,maxWidth:1200,imageQuality:75);
      if(file==null||!mounted)return;
      final size=await file.length();
      if(size>20*1024*1024) {if(mounted)toast(context,'Choose a file smaller than 20 MB');return;}
      final bytes=await file.readAsBytes();
      if(!mounted)return;
      setState(() {kind=type;mediaBytes=bytes;mediaName=file.name;});
    } catch (error) {
      if(mounted)toast(context,'Media selection unavailable: $error');
    }
  }

  Future<String?> uploadPicked(String folder) async {
    if(mediaBytes==null||mediaName==null)return null;
    final s=TalaashScope.of(context);
    setState((){uploading=true;uploadProgress=0;});
    try{
      final url=await s.uploadImage(folder,mediaBytes!,mediaName!,
          onProgress:(v){if(mounted)setState(()=>uploadProgress=v);});
      return url;
    }catch(e){
      if(mounted)toast(context,'$e');
      return null;
    }finally{
      if(mounted)setState(()=>uploading=false);
    }
  }
  Widget imagePickerRow(String label)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const SizedBox(height:6),
    SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:uploading?null:()=>pickMedia('Photo'),
      style:OutlinedButton.styleFrom(padding:const EdgeInsets.symmetric(vertical:16),side:const BorderSide(color:Pal.olive,width:1.4),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18)),foregroundColor:Pal.tealDeep,textStyle:const TextStyle(fontWeight:FontWeight.w800)),
      icon:const Icon(Icons.add_photo_alternate_outlined),label:Text(mediaName==null?label:'Change image'))),
    SelectedMediaPreview(bytes:mediaBytes,name:mediaName),
    if(uploading)...[LinearProgressIndicator(value:uploadProgress>0?uploadProgress:null),
      const SizedBox(height:6),secondary('Uploading ${(uploadProgress*100).round()}%')],
  ]);
  @override void dispose(){a.dispose();b.dispose();c.dispose();d.dispose();super.dispose();}
  @override Widget build(BuildContext context){final s=TalaashScope.of(context);final mode=widget.mode;
  if(!initialized){initialized=true;
  if(mode=='edit_gig'){final g=s.gig(s.activeGigId);if(g!=null){a.text=g.title;b.text='${g.price}';c.text=g.description;category=g.category;}}
  if(mode=='edit_project'){final p=s.project(s.activeProjectId);if(p!=null){a.text=p.title;b.text='${p.budget}';c.text=p.description;category=p.category;}}
  if(mode=='edit_profile'){a.text=s.name;b.text=s.about;c.text=s.skills;d.text='${s.semester}';}
  }
  final isPost=mode=='create_post', isPortfolio=mode=='add_portfolio_project',isProfile=mode=='edit_profile',isGig=mode.contains('gig'),isEdit=mode.startsWith('edit_');
  final title={'create_post':'Create Post','create_gig':'Create Gig','edit_gig':'Edit Gig','post_project':'Post Project','edit_project':'Edit Project','edit_profile':'Edit Profile','add_portfolio_project':'Add Portfolio Project'}[mode]??'Create';
  return TPage(title:title,tag:'CREATE / MANAGE',subtitle:'Complete the fields below. Changes are saved to your Talaash account.',children:[
    TCard(child:Form(key:keyForm,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      if(isPost)...[
        TInput('What have you been working on?',controller:a,validator:requiredText,maxLines:5,hint:'Share a win, a project or a question...'),
        const Text('Type of update',style:TextStyle(fontSize:13.5,fontWeight:FontWeight.w800)),const SizedBox(height:10),
        Wrap(spacing:9,children:[for(final k in ['Update','Photo','Video','Project'])ChoiceChip(label:Text(k),selected:kind==k,onSelected:(_){
          if(k=='Photo'||k=='Video'){pickMedia(k);}else{setState(() {kind=k;mediaBytes=null;mediaName=null;});}
        })]),
        SelectedMediaPreview(bytes:mediaBytes,name:mediaName,video:kind=='Video'),
        const SizedBox(height:12),secondary('Photos upload to your Talaash storage and appear in the feed.'),
      ] else if(isProfile)...[
        TInput('Full name',controller:a,validator:requiredText,icon:Icons.person_outline,hint:'Your full name'),TInput('About',controller:b,validator:requiredText,maxLines:3,helper:'Who you are, what you build, what you are looking for.'),TInput('Skills',controller:c,validator:requiredText,icon:Icons.bolt_outlined,hint:'Flutter, AI, Python',helper:'Separate skills with commas. Smart matching uses these.'),TInput('Semester',controller:d,keyboardType:TextInputType.number,icon:Icons.school_outlined,hint:'6',validator:(v){final n=int.tryParse(v??'');return n==null||n<1||n>12?'Enter semester 1–12':null;}),imagePickerRow('Add profile photo'),
      ] else if(isPortfolio)...[
        TInput('Project name',controller:a,validator:requiredText,icon:Icons.folder_special_outlined),TInput('Project description',controller:c,maxLines:3,validator:requiredText,helper:'What you built, tools used and the result.'),imagePickerRow('Add project image'),
      ] else ...[
        TInput(isGig?'Gig title':'Project title',controller:a,icon:Icons.title_rounded,hint:isGig?'I will build your Flutter app UI':'Need a landing page for my shop',helper:'Clear titles get more clicks.',validator:(v)=>v==null||v.trim().length<6?'Title must have at least 6 characters':null),
        TInput(isGig?'Starting price (PKR)':'Budget (PKR)',controller:b,keyboardType:TextInputType.number,validator:positivePrice,icon:Icons.payments_outlined,hint:'15000'),
        const Text('Category',style:TextStyle(fontSize:13.5,fontWeight:FontWeight.w800)),const SizedBox(height:8),
        DropdownButtonFormField<String>(initialValue:category,decoration:const InputDecoration(prefixIcon:Icon(Icons.category_outlined,color:Pal.tealDeep,size:21)),items:[for(final v in ['Development','Design','AI & Data','Writing','Marketing'])DropdownMenuItem(value:v,child:Text(v))],onChanged:(v)=>setState(()=>category=v??category)),const SizedBox(height:15),
        TInput('Detailed description',controller:c,maxLines:5,helper:'What is included, delivery time and what you need from the client.',validator:(v)=>v==null||v.trim().length<20?'Description must have at least 20 characters':null),
      ],
      const SizedBox(height:14),SizedBox(width:double.infinity,child:TButton(isEdit?'Save changes':'Publish',icon:Icons.check_rounded,onTap:()async{if(uploading||!keyForm.currentState!.validate())return;
      if(isPost){if((kind=='Photo'||kind=='Video')&&mediaName==null){toast(context,'Select a $kind file before publishing');return;}String? url;if(kind=='Photo'){url=await uploadPicked('posts');if(url==null)return;}if(!context.mounted)return;s.createPost(a.text.trim(),kind,mediaBytes:mediaBytes,mediaName:mediaName,mediaUrl:url);toast(context,'Post published');Nav.replace(context,'student_home');}
      else if(isProfile){String? url;if(mediaBytes!=null){url=await uploadPicked('profile');if(url==null)return;}if(!context.mounted)return;s.editProfile(a.text.trim(),b.text.trim(),c.text.trim(),int.parse(d.text),nextPhotoUrl:url);toast(context,'Profile saved');Navigator.pop(context);}
      else if(isPortfolio){String url='';if(mediaBytes!=null){final uploaded=await uploadPicked('portfolio');if(uploaded==null)return;url=uploaded;}if(!context.mounted)return;s.addPortfolio(a.text.trim(),description:c.text.trim(),imageUrl:url);toast(context,'Portfolio updated');Nav.replace(context,'portfolio');}
      else if(isGig){if(isEdit){final g=s.gig(s.activeGigId);if(g!=null)s.editGig(g,a.text.trim(),category,int.parse(b.text),c.text.trim());toast(context,'Gig updated');Nav.replace(context,'gig_details');}else{s.createGig(a.text.trim(),category,int.parse(b.text),c.text.trim());toast(context,'Gig published');Nav.replace(context,'my_gigs');}}
      else{if(isEdit){final p=s.project(s.activeProjectId);if(p!=null)s.editProject(p,a.text.trim(),category,int.parse(b.text),c.text.trim());toast(context,'Project updated');Nav.replace(context,'project_details');}else{s.createProject(a.text.trim(),category,int.parse(b.text),c.text.trim());toast(context,'Project published');Nav.replace(context,'my_projects');}}

      }))
    ]))),
    if(!isPost)TCard(color:Pal.lilac,child:Row(children:[const Icon(Icons.tips_and_updates_outlined,color:Pal.purple),const SizedBox(width:12),Expanded(child:secondary('Published content is saved to your account and visible to signed-in Talaash users.'))]))
  ]);
  }
}

class AuthEditor extends StatefulWidget {
  const AuthEditor({super.key, required this.mode});
  final String mode;
  @override
  State<AuthEditor> createState() => _AuthEditorState();
}

class _AuthEditorState extends State<AuthEditor> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController(),
      password = TextEditingController(),
      confirmPassword = TextEditingController(),
      fullName = TextEditingController();
  bool hidden = true;
  bool resetSent = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    fullName.dispose();
    super.dispose();
  }

  Future<void> submit(TalaashStore s) async {
    if (!form.currentState!.validate()) return;
    final vm = TalaashScope.auth(context);
    switch (widget.mode) {
      case 'sign_in':
        final user = await vm.signIn(email.text.trim(), password.text);
        if (!mounted) return;
        if (user == null) {
          toast(context, vm.error ?? 'Sign in failed');
          return;
        }
        if (user.name.isNotEmpty) s.name = user.name;
        s.email = email.text.trim();
        s.role = user.role;
        if (!user.emailVerified) {
          toast(context, 'Please verify your email to continue. We can resend the link.');
          Nav.go(context, 'email_verification');
          return;
        }
        s.login(email.text.trim(), user.role);
        Nav.replace(
            context,
            user.role == 'client'
                ? 'client_home'
                : user.role == 'admin'
                    ? 'admin_dashboard'
                    : 'student_home');
        break;
      case 'sign_up':
        final ok = await vm.signUp(
          name: fullName.text.trim(),
          email: email.text.trim(),
          password: password.text,
          role: s.role,
        );
        if (!mounted) return;
        if (!ok) {
          toast(context, vm.error ?? 'Sign up failed');
          return;
        }
        s.name = fullName.text.trim();
        s.email = email.text.trim();
        toast(context, 'Verification email sent. Please check your inbox.');
        Nav.go(context, 'email_verification');
        break;
      case 'email_verification':
        final ok = await vm.checkVerified();
        if (!mounted) return;
        if (ok) {
          s.signedIn = true;
          s.refresh();
          Nav.replace(context, 'onboarding');
        } else {
          toast(context, 'Email not verified yet. Check your inbox and spam folder.');
        }
        break;
      default:
        final ok = await vm.sendReset(email.text.trim());
        if (!mounted) return;
        if (ok) {
          setState(() => resetSent = true);
        } else {
          toast(context, vm.error ?? 'Could not send reset link');
        }
    }
  }


  Future<void> socialSignIn(TalaashStore s, {required String provider}) async {
    final vm = TalaashScope.auth(context);
    final result = provider == 'google'
        ? await vm.signInWithGoogle()
        : provider == 'github'
            ? await vm.signInWithGitHub()
            : await vm.signInWithApple();
    if (!mounted) return;
    if (result == null) {
      toast(context, vm.error ?? 'Sign-in failed. Please try again.');
      return;
    }
    var user = result.user;
    var isNew = false;
    if (result.needsRole) {
      final role = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: Pal.bg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('How will you use Talaash?',
              style: TextStyle(color: Pal.purple, fontWeight: FontWeight.w700)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.school_outlined, color: Pal.olive, size: 30),
              title: const Text('Student', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Showcase skills and find projects'),
              onTap: () => Navigator.pop(dialogContext, 'student'),
            ),
            ListTile(
              leading: const Icon(Icons.business_center_outlined, color: Pal.olive, size: 30),
              title: const Text('Client', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Hire emerging talent for your ideas'),
              onTap: () => Navigator.pop(dialogContext, 'client'),
            ),
          ]),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (role == null) {
        await vm.signOut();
        if (mounted) toast(context, 'Sign-in cancelled.');
        return;
      }
      user = await vm.completeSocialSignUp(role);
      isNew = true;
      if (!mounted) return;
      if (user == null) {
        toast(context, vm.error ?? 'Could not finish sign-up. Please try again.');
        return;
      }
    }
    final signedInUser = user!;
    if (signedInUser.name.isNotEmpty) s.name = signedInUser.name;
    s.email = signedInUser.email;
    s.role = signedInUser.role;
    s.login(signedInUser.email, signedInUser.role);
    Nav.replace(
        context,
        isNew
            ? 'onboarding'
            : signedInUser.role == 'client'
                ? 'client_home'
                : signedInUser.role == 'admin'
                    ? 'admin_dashboard'
                    : 'student_home');
  }

  Widget socialButton({
    required String label,
    required Widget mark,
    required VoidCallback onTap,
  }) =>
      SizedBox(
        width: double.infinity,
        height: 52,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            backgroundColor: context.surfaceColor,
            foregroundColor: context.inkColor,
            side: BorderSide(color: context.lineColor),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            mark,
            const SizedBox(width: 12),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final mode = widget.mode;
    final signup = mode == 'sign_up',
        signin = mode == 'sign_in',
        verify = mode == 'email_verification';
    final title = signin
        ? 'Welcome back.'
        : signup
        ? "Let's get you in."
        : verify
        ? 'Verify email'
        : 'Reset your password';
    final label = signin
        ? 'Sign in'
        : signup
        ? 'Continue'
        : verify
        ? 'I have verified my email'
        : 'Send reset instructions';
    return TPage(
      title: title,
      subtitle: signin
          ? 'Use your email and password to continue.'
          : signup
          ? 'Build a profile people can remember.'
          : verify
          ? 'We sent a verification link to ${s.email}. Open the email, tap the link, then come back here and tap the button below. If you do not see it within a few minutes, check spam/promotions or resend below.'
          : 'Enter the email you signed up with and we will send you a reset link. Please also check your spam folder.',
      tag: 'TALAASH / ACCOUNT',
      nav: false,
      children: [
        if (signin || signup) ...[
          // Website auth toggle: selected side fills plum, smooth slide.
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: const Color(0xFFEFEBE4),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              for (final (label, route, active) in [
                ('Create account', 'sign_up', signup),
                ('Log in', 'sign_in', signin),
              ])
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      color: active ? Pal.purple : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: active
                          ? [BoxShadow(color: Pal.purple.withValues(alpha: .32), blurRadius: 14, offset: const Offset(0, 6))]
                          : null,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: active ? null : () => Nav.replace(context, route),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 240),
                            style: TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: active ? Colors.white : Pal.purple,
                            ),
                            child: Text(label, textAlign: TextAlign.center),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ],
        if (resetSent) ...[
          TCard(
            color: Pal.lilac,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.mark_email_read_outlined, color: Pal.tealDeep, size: 26),
                const SizedBox(width: 11),
                Expanded(child: tTitle('Reset link sent', size: 19)),
              ]),
              const SizedBox(height: 9),
              secondary('If an account exists for ${email.text.trim()}, a password reset link has been sent. Open the email, tap the link and choose a new password. If it does not arrive in a few minutes, check your spam folder, then tap Send again.'),
              const SizedBox(height: 14),
              TButton('Back to sign in', icon: Icons.login_rounded, onTap: () => Nav.go(context, 'sign_in')),
            ]),
          ),
        ],
        TCard(
          child: Form(
            key: form,
            child: Column(children: [
              if (signup)
                TInput('Full name', controller: fullName, validator: requiredText, icon: Icons.person_outline, hint: 'Your full name'),
              if (!verify)
                TInput('Email address',
                    controller: email,
                    keyboardType: TextInputType.emailAddress, icon: Icons.mail_outline_rounded, hint: 'you@example.com',
                    helper: signup && s.role == 'student'
                        ? 'Students must register with their university email (.edu.pk)'
                        : null,
                    validator: (v) {
                      final text = (v ?? '').trim();
                      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
                        return 'Enter a valid email address';
                      }
                      if (signup && !AccessConfig.canRegisterAs(s.role, text)) {
                        return AccessConfig.studentEmailError;
                      }
                      return null;
                    }),
              if (signin || signup)
                TInput('Password', hint: 'Minimum 8 characters', icon: Icons.lock_outline_rounded,
                    controller: password,
                    obscure: hidden,
                    validator: (v) => (v ?? '').length >= 8
                        ? null
                        : 'Password must have 8+ characters'),
              if (signup)
                TInput('Confirm password', icon: Icons.lock_outline_rounded, hint: 'Repeat your password',
                    controller: confirmPassword,
                    obscure: hidden,
                    validator: (v) =>
                    v == password.text ? null : 'Passwords do not match'),
              if (signin || signup)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => setState(() => hidden = !hidden),
                    icon: Icon(hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined),
                    label: Text(hidden ? 'Show password' : 'Hide password'),
                  ),
                ),
              const SizedBox(height: 7),
              SizedBox(
                width: double.infinity,
                child: ListenableBuilder(
                  listenable: TalaashScope.auth(context),
                  builder: (context, _) => TButton(
                    TalaashScope.auth(context).loading ? 'Please wait...' : label,
                    onTap: () => submit(s),
                  ),
                ),
              ),
              if (verify)
                TextButton(
                  onPressed: () async {
                    final vm = TalaashScope.auth(context);
                    final ok = await vm.resendVerification();
                    if (mounted) {
                      toast(context, ok ? 'Verification email sent again.' : (vm.error ?? 'Could not resend the email'));
                    }
                  },
                  child: const Text('Resend verification email'),
                ),
            ]),
          ),
        ),
        if (signin || signup) ...[
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: Divider(color: context.lineColor)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('or continue with',
                  style: TextStyle(color: context.mutedColor, fontSize: 13)),
            ),
            Expanded(child: Divider(color: context.lineColor)),
          ]),
          const SizedBox(height: 16),
          ListenableBuilder(
            listenable: TalaashScope.auth(context),
            builder: (context, _) {
              final busy = TalaashScope.auth(context).loading;
              return Column(children: [
                socialButton(
                  label: 'Continue with Google',
                  mark: const Text('G',
                      style: TextStyle(
                          color: Color(0xFF4285F4),
                          fontSize: 22,
                          fontWeight: FontWeight.w800)),
                  onTap: busy ? () {} : () => socialSignIn(s, provider: 'google'),
                ),
                const SizedBox(height: 12),
                socialButton(
                  label: 'Continue with GitHub',
                  mark: Icon(Icons.code_rounded, color: context.inkColor, size: 24),
                  onTap: busy ? () {} : () => socialSignIn(s, provider: 'github'),
                ),
                const SizedBox(height: 12),
                socialButton(
                  label: 'Continue with Apple',
                  mark: Icon(Icons.apple, color: context.inkColor, size: 24),
                  onTap: busy ? () {} : () => socialSignIn(s, provider: 'apple'),
                ),
              ]);
            },
          ),
          const SizedBox(height: 8),
        ],
        if (signin) ...[
          TextButton(
              onPressed: () => Nav.go(context, 'forgot_password'),
              child: const Text('Forgot password?')),
          TextButton(
              onPressed: () => Nav.go(context, 'sign_up'),
              child: const Text('New here? Create an account')),
        ],
        if (signup)
          TextButton(
              onPressed: () => Nav.go(context, 'sign_in'),
              child: const Text('Already registered? Sign in')),
      ],
    );
  }
}