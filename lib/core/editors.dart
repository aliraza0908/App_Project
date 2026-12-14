import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/media.dart';
import '../data/store.dart';
import '../data/auth_repository.dart';
import '../widgets/pieces.dart';
import 'router.dart';
import 'theme.dart';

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
  final ImagePicker picker=ImagePicker();
  Future<void> pickMedia(String type) async {
    try {
      final XFile? file=type=='Video'
          ? await picker.pickVideo(source:ImageSource.gallery,maxDuration:const Duration(minutes:3))
          : await picker.pickImage(source:ImageSource.gallery,maxWidth:1500,imageQuality:78);
      if(file==null||!mounted)return;
      final size=await file.length();
      if(size>20*1024*1024) {if(mounted)toast(context,'Choose a file smaller than 20 MB for this demo');return;}
      final bytes=type=='Photo'?await file.readAsBytes():null;
      if(!mounted)return;
      setState(() {kind=type;mediaBytes=bytes;mediaName=file.name;});
    } catch (error) {
      if(mounted)toast(context,'Media selection unavailable: $error');
    }
  }

  @override void dispose(){a.dispose();b.dispose();c.dispose();d.dispose();super.dispose();}
  @override Widget build(BuildContext context){final s=TalaashScope.of(context);final mode=widget.mode;
  if(!initialized){initialized=true;
  if(mode=='edit_gig'){final g=s.gig(s.activeGigId);if(g!=null){a.text=g.title;b.text='${g.price}';c.text=g.description;category=g.category;}}
  if(mode=='edit_project'){final p=s.project(s.activeProjectId);if(p!=null){a.text=p.title;b.text='${p.budget}';c.text=p.description;category=p.category;}}
  if(mode=='edit_profile'){a.text=s.name;b.text=s.about;c.text=s.skills;d.text='${s.semester}';}
  }
  final isPost=mode=='create_post', isPortfolio=mode=='add_portfolio_project',isProfile=mode=='edit_profile',isGig=mode.contains('gig'),isEdit=mode.startsWith('edit_');
  final title={'create_post':'Create Post','create_gig':'Create Gig','edit_gig':'Edit Gig','post_project':'Post Project','edit_project':'Edit Project','edit_profile':'Edit Profile','add_portfolio_project':'Add Portfolio Project'}[mode]??'Create';
  return TPage(title:title,tag:'CREATE / MANAGE',subtitle:'Complete the fields below. Changes are saved in demo app memory.',children:[
    TCard(child:Form(key:keyForm,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      if(isPost)...[
        TInput('What have you been working on?',controller:a,validator:requiredText,maxLines:5),
        const Text('Type of update',style:TextStyle(fontWeight:FontWeight.bold)),const SizedBox(height:8),
        Wrap(spacing:9,children:[for(final k in ['Update','Photo','Video','Project'])ChoiceChip(label:Text(k),selected:kind==k,onSelected:(_){
          if(k=='Photo'||k=='Video'){pickMedia(k);}else{setState(() {kind=k;mediaBytes=null;mediaName=null;});}
        })]),
        SelectedMediaPreview(bytes:mediaBytes,name:mediaName,video:kind=='Video'),
        const SizedBox(height:12),secondary('Photo/Video selects a REAL file from your device. Content stays on this device; no upload server is connected.'),
      ] else if(isProfile)...[
        TInput('Full name',controller:a,validator:requiredText),TInput('About',controller:b,validator:requiredText,maxLines:3),TInput('Skills (comma separated)',controller:c,validator:requiredText),TInput('Semester',controller:d,keyboardType:TextInputType.number,validator:(v){final n=int.tryParse(v??'');return n==null||n<1||n>12?'Enter semester 1–12':null;}),
      ] else if(isPortfolio)...[
        TInput('Project name',controller:a,validator:requiredText),TInput('Project description',controller:c,maxLines:3,validator:requiredText),
      ] else ...[
        TInput(isGig?'Gig title':'Project title',controller:a,validator:(v)=>v==null||v.trim().length<6?'Title must have at least 6 characters':null),
        TInput(isGig?'Starting price (PKR)':'Budget (PKR)',controller:b,keyboardType:TextInputType.number,validator:positivePrice),
        const Text('Category',style:TextStyle(fontWeight:FontWeight.w600)),
        DropdownButtonFormField<String>(initialValue:category,items:[for(final v in ['Development','Design','AI & Data','Writing','Marketing'])DropdownMenuItem(value:v,child:Text(v))],onChanged:(v)=>setState(()=>category=v??category)),const SizedBox(height:15),
        TInput('Detailed description',controller:c,maxLines:5,validator:(v)=>v==null||v.trim().length<20?'Description must have at least 20 characters':null),
      ],
      const SizedBox(height:14),SizedBox(width:double.infinity,child:TButton(isEdit?'Save changes':'Publish',icon:Icons.check_rounded,onTap:(){if(!keyForm.currentState!.validate())return;
      if(isPost){if((kind=='Photo'||kind=='Video')&&mediaName==null){toast(context,'Select a $kind file before publishing');return;}s.createPost(a.text.trim(),kind,mediaBytes:mediaBytes,mediaName:mediaName);toast(context,'Post published locally');Nav.replace(context,'student_home');}
      else if(isProfile){s.editProfile(a.text.trim(),b.text.trim(),c.text.trim(),int.parse(d.text));Navigator.pop(context);}
      else if(isPortfolio){s.addPortfolio(a.text.trim(),description:c.text.trim());toast(context,'Portfolio updated locally');Nav.replace(context,'portfolio');}
      else if(isGig){if(isEdit){final g=s.gig(s.activeGigId);if(g!=null)s.editGig(g,a.text.trim(),category,int.parse(b.text),c.text.trim());toast(context,'Gig updated locally');Nav.replace(context,'gig_details');}else{s.createGig(a.text.trim(),category,int.parse(b.text),c.text.trim());toast(context,'Gig published locally');Nav.replace(context,'my_gigs');}}
      else{if(isEdit){final p=s.project(s.activeProjectId);if(p!=null)s.editProject(p,a.text.trim(),category,int.parse(b.text),c.text.trim());toast(context,'Project updated locally');Nav.replace(context,'project_details');}else{s.createProject(a.text.trim(),category,int.parse(b.text),c.text.trim());toast(context,'Project published locally');Nav.replace(context,'my_projects');}}

      }))
    ]))),
    if(!isPost)TCard(color:Pal.lilac,child:Row(children:[const Icon(Icons.tips_and_updates_outlined,color:Pal.purple),const SizedBox(width:12),Expanded(child:secondary('Drafts are local to this session. No backend or remote storage is connected.'))]))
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
  bool loading = false;
  final repo = AuthRepository();

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    fullName.dispose();
    super.dispose();
  }

  Future<void> submit(TalaashStore s) async {
    if (loading || !form.currentState!.validate()) return;
    setState(() => loading = true);
    try {
      switch (widget.mode) {
        case 'sign_in':
          final p = await repo.signIn(email.text.trim(), password.text);
          final role = (p['role'] as String?) ?? 'student';
          s.name = (p['name'] as String?) ?? s.name;
          s.login(email.text.trim(), role);
          if (!mounted) return;
          Nav.replace(
              context,
              role == 'client'
                  ? 'client_home'
                  : role == 'admin'
                  ? 'admin_dashboard'
                  : 'student_home');
          break;
        case 'sign_up':
          await repo.signUp(
            name: fullName.text.trim(),
            email: email.text.trim(),
            password: password.text,
            role: s.role,
          );
          s.name = fullName.text.trim();
          s.email = email.text.trim();
          if (!mounted) return;
          toast(context, 'Verification email bhej di gayi hai');
          Nav.go(context, 'email_verification');
          break;
        case 'email_verification':
          final ok = await repo.checkVerified();
          if (!mounted) return;
          if (ok) {
            s.signedIn = true;
            s.refresh();
            Nav.replace(context, 'onboarding');
          } else {
            toast(context, 'Email abhi verify nahi hui. Inbox/Spam check karein');
          }
          break;
        default:
          await repo.sendReset(email.text.trim());
          if (!mounted) return;
          toast(context, 'Reset link email par bhej diya gaya hai');
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) toast(context, AuthRepository.message(e));
    } catch (e) {
      if (mounted) toast(context, 'Error: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final mode = widget.mode;
    final signup = mode == 'sign_up',
        signin = mode == 'sign_in',
        verify = mode == 'email_verification';
    final title = signin
        ? 'Welcome back'
        : signup
        ? 'Create your account'
        : verify
        ? 'Verify email'
        : 'Reset your password';
    final label = loading
        ? 'Please wait...'
        : signin
        ? 'Sign in'
        : signup
        ? 'Continue'
        : verify
        ? 'I have verified my email'
        : 'Send reset instructions';
    return TPage(
      title: title,
      subtitle: signin
          ? 'Sign in to access your work and network.'
          : signup
          ? 'Choose your future with a student-first community.'
          : verify
          ? 'Humne ${s.email} par verification link bheja hai. Link par click karke yahan wapas aayen.'
          : 'Apni email likhein, hum reset link bhej dein ge.',
      tag: 'TALAASH / ACCOUNT',
      nav: false,
      children: [
        TCard(
          child: Form(
            key: form,
            child: Column(children: [
              if (signup)
                TInput('Full name', controller: fullName, validator: requiredText),
              if (!verify)
                TInput('Email address',
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      final text = (v ?? '').trim();
                      return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)
                          ? null
                          : 'Enter a valid email address';
                    }),
              if (signin || signup)
                TInput('Password (minimum 8 characters)',
                    controller: password,
                    obscure: hidden,
                    validator: (v) => (v ?? '').length >= 8
                        ? null
                        : 'Password must have 8+ characters'),
              if (signup)
                TInput('Confirm password',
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
                child: TButton(label, onTap: () => submit(s)),
              ),
              if (verify)
                TextButton(
                  onPressed: () async {
                    try {
                      await repo.resendVerification();
                      if (mounted) toast(context, 'Email dobara bhej di gayi');
                    } on FirebaseAuthException catch (e) {
                      if (mounted) toast(context, AuthRepository.message(e));
                    }
                  },
                  child: const Text('Email dobara bhejein'),
                ),
            ]),
          ),
        ),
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