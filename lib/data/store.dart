import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

class TPost {
  TPost(this.id, this.author, this.text, {this.kind = 'Update', this.likes = 0, this.liked = false, this.saved = false, List<String>? comments, this.mediaBytes, this.mediaName}) : comments = comments ?? [];
  final int id;
  String author, text, kind;
  int likes;
  bool liked, saved;
  final List<String> comments;
  Uint8List? mediaBytes;
  String? mediaName;
}
class TGig {
  TGig(this.id, this.title, this.category, this.price, this.description, this.owner, {this.saved = false});
  final int id;
  String title, category, description, owner;
  int price;
  bool saved;
}
class TProject {
  TProject(this.id, this.title, this.category, this.budget, this.description, this.client, {this.status = 'Open'});
  final int id;
  String title, category, description, client, status;
  int budget;
}
class TMember {
  TMember(this.id, this.name, this.skill, this.semester, this.rate, {this.connected = false, this.shortlisted = false, this.blocked = false});
  final int id;
  String name, skill;
  int semester, rate;
  bool connected, shortlisted, blocked;
}
class TApplication {
  TApplication(this.projectId, this.memberId, this.message, {this.status = 'Pending'});
  final int projectId, memberId;
  final String message;
  String status;
}
class TChat {
  TChat(this.text, this.mine, this.time);
  final String text, time;
  final bool mine;
}
class TReport {
  TReport(this.id, this.topic, {this.resolved = false});
  final int id;
  final String topic;
  bool resolved;
}

class TalaashStore extends ChangeNotifier {
  String role = 'student';
  String name = 'Ali';
  String email = 'ali.student@example.com';
  String about = 'Flutter developer • Open to student-first projects';
  String skills = 'Flutter, UI Design, Dart';
  int semester = 5;
  bool signedIn = false;
  bool notificationsEnabled = true;
  bool onlySavedFeed = false;
  bool discoverable = true;
  bool moderationEnabled = true;
  bool hiringEnabled = true;
  String search = '';
  String category = 'All';
  int? activePostId = 1, activeGigId = 1, activeProjectId = 1, activeMemberId = 1;
  bool applyProjectMode = false;
  int maxRate = 40000, minSemester = 1;
  final Map<int,String> gigApplications = {};
  final Set<int> savedProjects = {};
  final List<String> alerts = ['Welcome to Talaash', 'Your portfolio is ready to complete', 'New Flutter projects are available'];
  final List<String> portfolio = ['Campus Event App', 'Portfolio Landing Page'];
  final Map<String,String> portfolioDetails = {'Campus Event App':'Flutter mobile application with event cards and ticket booking UI.','Portfolio Landing Page':'Responsive personal website showcasing student skills.'};
  final List<TPost> posts = [
    TPost(1,'Ayesha Khan','My latest mobile dashboard concept is live. Feedback from designers is welcome!',kind:'Photo',likes:24),
    TPost(2,'Hamza Tariq','Built an event booking prototype in Flutter. Sharing the UI flow this week.',kind:'Project',likes:18),
    TPost(3,'Ali','Started building Talaash to connect students with meaningful work.',likes:9),
  ];
  final List<TGig> gigs = [
    TGig(1,'Flutter mobile UI from Figma','Development',12000,'Responsive Dart widgets, clean components, polished animations.','Ayesha Khan'),
    TGig(2,'Brand identity starter kit','Design',8000,'Logo direction, color palette, social templates and handoff.','Hamza Tariq'),
    TGig(3,'Landing page & SEO setup','Development',15000,'Performance-first marketing page with accessibility review.','Ali'),
  ];
  final List<TProject> projects = [
    TProject(1,'Booking app interface refresh','Development',35000,'Redesign booking screens with a clear user journey and reusable widgets.','Northstar Studio'),
    TProject(2,'Student portfolio branding','Design',18000,'Create a consistent brand kit and portfolio templates.','Horizon Labs'),
    TProject(3,'AI study assistant UX','AI & Data',42000,'Design an approachable study assistant with responsible AI guidance.','Bright Future'),
  ];
  final List<TMember> members = [
    TMember(1,'Ayesha Khan','UI/UX Design',6,10000),
    TMember(2,'Hamza Tariq','Flutter Development',5,15000),
    TMember(3,'Sara Ahmed','AI & Data',7,22000),
    TMember(4,'Bilal Aslam','Copywriting',4,6000),
    TMember(5,'Zoya Malik','Brand Design',3,9000),
  ];
  final List<TApplication> applications = [TApplication(1,2,'I can deliver a reusable Flutter component kit.')];
  final List<TChat> chats = [
    TChat('Hi, can we discuss your booking app project?',false,'10:24'),
    TChat('Sure! I can share the wireframes today.',true,'10:26'),
  ];
  final List<TReport> reports = [TReport(1,'Report: suspicious post'), TReport(2,'Report: inaccurate gig price')];
  int _next = 30;
  Timer? _saveTimer;
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();
  static const _storageKey = 'talaash_frontend_v2';
  void refresh() {
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 180), () { unawaited(saveSnapshot()); });
  }

  /// Read-only local demo state: NO server, real accounts, or live AI.
  Future<void> loadSnapshot() async {
    try {
      final raw = await _prefs.getString(_storageKey);
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      name = data['name'] as String? ?? name;
      email = data['email'] as String? ?? email;
      about = data['about'] as String? ?? about;
      skills = data['skills'] as String? ?? skills;
      semester = (data['semester'] as num?)?.toInt() ?? semester;
      role = data['role'] as String? ?? role;
      notificationsEnabled = data['notificationsEnabled'] as bool? ?? notificationsEnabled;
      onlySavedFeed = data['onlySavedFeed'] as bool? ?? onlySavedFeed;
      discoverable = data['discoverable'] as bool? ?? discoverable;
      moderationEnabled = data['moderationEnabled'] as bool? ?? moderationEnabled;
      hiringEnabled = data['hiringEnabled'] as bool? ?? hiringEnabled;
      _next = (data['next'] as num?)?.toInt() ?? _next;
      void restore<T>(String key, List<T> list, T Function(Map<String,dynamic>) fromMap) {
        final rawList = data[key];
        if (rawList is List) {
          list..clear()..addAll(rawList.whereType<Map>().map((x) => fromMap(Map<String,dynamic>.from(x))));
        }
      }
      restore<TPost>('posts',posts,(x)=>TPost((x['id'] as num).toInt(),x['author'] as String,x['text'] as String,kind:x['kind'] as String? ?? 'Update',likes:(x['likes'] as num?)?.toInt()??0,liked:x['liked']==true,saved:x['saved']==true,comments:List<String>.from(x['comments']??[]),mediaName:x['mediaName'] as String?));
      restore<TGig>('gigs',gigs,(x)=>TGig((x['id'] as num).toInt(),x['title'] as String,x['category'] as String,(x['price'] as num).toInt(),x['description'] as String,x['owner'] as String,saved:x['saved']==true));
      restore<TProject>('projects',projects,(x)=>TProject((x['id'] as num).toInt(),x['title'] as String,x['category'] as String,(x['budget'] as num).toInt(),x['description'] as String,x['client'] as String,status:x['status'] as String? ?? 'Open'));
      restore<TMember>('members',members,(x)=>TMember((x['id'] as num).toInt(),x['name'] as String,x['skill'] as String,(x['semester'] as num).toInt(),(x['rate'] as num).toInt(),connected:x['connected']==true,shortlisted:x['shortlisted']==true,blocked:x['blocked']==true));
      restore<TApplication>('applications',applications,(x)=>TApplication((x['projectId'] as num).toInt(),(x['memberId'] as num).toInt(),x['message'] as String,status:x['status'] as String? ?? 'Pending'));
      restore<TChat>('chats',chats,(x)=>TChat(x['text'] as String,x['mine']==true,x['time'] as String));
      restore<TReport>('reports',reports,(x)=>TReport((x['id'] as num).toInt(),x['topic'] as String,resolved:x['resolved']==true));
      if (data['portfolio'] is List) {portfolio..clear()..addAll(List<String>.from(data['portfolio']));}
      if(data['portfolioDetails'] is Map){portfolioDetails..clear()..addAll((data['portfolioDetails'] as Map).map((k,v)=>MapEntry(k.toString(),v.toString())));}
      if (data['alerts'] is List) {alerts..clear()..addAll(List<String>.from(data['alerts']));}
      if (data['savedProjects'] is List) {savedProjects..clear()..addAll((data['savedProjects'] as List).map((x)=>(x as num).toInt()));}
      if (data['gigApplications'] is Map) {gigApplications..clear()..addAll((data['gigApplications'] as Map).map((k,v)=>MapEntry(int.parse(k.toString()),v.toString())));}
      notifyListeners();
    } catch (_) {
      // The app remains usable if local preferences are unavailable/corrupt.
    }
  }

  Map<String,dynamic> snapshot() => {
    'name':name,'email':email,'about':about,'skills':skills,'semester':semester,
    'role':role,'notificationsEnabled':notificationsEnabled,'onlySavedFeed':onlySavedFeed,
    'discoverable':discoverable,'moderationEnabled':moderationEnabled,'hiringEnabled':hiringEnabled,'next':_next,
    'portfolio':portfolio,'portfolioDetails':portfolioDetails,'alerts':alerts,'savedProjects':savedProjects.toList(),
    'gigApplications':gigApplications.map((k,v)=>MapEntry(k.toString(),v)),
    'posts':[for(final x in posts){'id':x.id,'author':x.author,'text':x.text,'kind':x.kind,'likes':x.likes,'liked':x.liked,'saved':x.saved,'comments':x.comments,'mediaName':x.mediaName}],
    'gigs':[for(final x in gigs){'id':x.id,'title':x.title,'category':x.category,'price':x.price,'description':x.description,'owner':x.owner,'saved':x.saved}],
    'projects':[for(final x in projects){'id':x.id,'title':x.title,'category':x.category,'budget':x.budget,'description':x.description,'client':x.client,'status':x.status}],
    'members':[for(final x in members){'id':x.id,'name':x.name,'skill':x.skill,'semester':x.semester,'rate':x.rate,'connected':x.connected,'shortlisted':x.shortlisted,'blocked':x.blocked}],
    'applications':[for(final x in applications){'projectId':x.projectId,'memberId':x.memberId,'message':x.message,'status':x.status}],
    'chats':[for(final x in chats){'text':x.text,'mine':x.mine,'time':x.time}],
    'reports':[for(final x in reports){'id':x.id,'topic':x.topic,'resolved':x.resolved}],
  };
  Future<void> saveSnapshot() async {
    try { await _prefs.setString(_storageKey,jsonEncode(snapshot())); } catch (_) { /* Demo still usable. */ }
  }
  Future<void> resetDemo() async {
    await _prefs.remove(_storageKey);
    role='student';name='Ali';signedIn=false;notifyListeners();
  }
  @override void dispose() {_saveTimer?.cancel();super.dispose();}

  int nextId() => _next++;
  void setRole(String next) {role = next; refresh();}
  void login(String value, String nextRole) {email = value; role = nextRole; signedIn = true; refresh();}
  void editProfile(String nextName,String nextAbout,String nextSkills,int nextSemester) {name=nextName; about=nextAbout;skills=nextSkills;semester=nextSemester;refresh();}
  TPost? post(int? id) {for (final p in posts) {if (p.id==id) return p;} return posts.isEmpty?null:posts.first;}
  TGig? gig(int? id) {for (final g in gigs) {if (g.id==id) return g;} return gigs.isEmpty?null:gigs.first;}
  TProject? project(int? id) {for (final p in projects) {if (p.id==id) return p;} return projects.isEmpty?null:projects.first;}
  TMember? member(int? id) {for (final m in members) {if (m.id==id) return m;} return members.isEmpty?null:members.first;}
  void createPost(String text,String kind,{Uint8List? mediaBytes,String? mediaName}) {posts.insert(0,TPost(nextId(),name,text,kind:kind,mediaBytes:mediaBytes,mediaName:mediaName)); alerts.insert(0,'Your $kind was published');refresh();}
  void toggleLike(TPost p) {p.liked=!p.liked;p.likes+=p.liked?1:-1;refresh();}
  void togglePostSave(TPost p) {p.saved=!p.saved; refresh();}
  void deletePost(TPost p) {posts.remove(p);refresh();}
  void comment(TPost p,String comment) {p.comments.add(comment);refresh();}
  void createGig(String title,String category,int price,String description) {gigs.insert(0,TGig(nextId(),title,category,price,description,name));refresh();}
  void editGig(TGig g,String title,String category,int price,String description) {g.title=title;g.category=category;g.price=price;g.description=description;refresh();}
  void deleteGig(TGig g) {gigs.remove(g);refresh();}
  void createProject(String title,String category,int budget,String description) {projects.insert(0,TProject(nextId(),title,category,budget,description,name));refresh();}
  void editProject(TProject p,String title,String category,int budget,String description) {p.title=title;p.category=category;p.budget=budget;p.description=description;refresh();}
  void deleteProject(TProject p) {projects.remove(p);refresh();}
  void apply(TProject p,String message) {if(applications.any((a)=>a.projectId==p.id&&a.memberId==0)) return; applications.add(TApplication(p.id,0,message));alerts.insert(0,'Application submitted for ${p.title}'); refresh();}
  void applyToGig(TGig gig,String proposal) {gigApplications[gig.id]=proposal;alerts.insert(0,'Applied to gig: ${gig.title}');refresh();}
  void updateApplication(TApplication a,String status) {a.status=status;refresh();}
  void toggleConnection(TMember m) {m.connected=!m.connected;refresh();}
  void toggleShortlist(TMember m) {m.shortlisted=!m.shortlisted;refresh();}
  void toggleBlocked(TMember m) {m.blocked=!m.blocked;refresh();}
  void toggleProjectSave(TProject p) {savedProjects.contains(p.id)?savedProjects.remove(p.id):savedProjects.add(p.id);refresh();}
  void sendMessage(String value) {chats.add(TChat(value,true,'Now'));refresh();}
  void addPortfolio(String title,{String description=''}) {portfolio.add(title);portfolioDetails[title]=description;refresh();}
  void removePortfolio(String title) {portfolio.remove(title);portfolioDetails.remove(title);refresh();}
  void toggleReport(TReport report) {report.resolved=!report.resolved;refresh();}
  void markAlertsRead() {alerts.clear();refresh();}
}
class TalaashScope extends InheritedNotifier<TalaashStore> {
  const TalaashScope({super.key,required TalaashStore store,required super.child}):super(notifier:store);
  static TalaashStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<TalaashScope>();
    assert(scope!=null,'TalaashScope missing');
    return scope!.notifier!;
  }
}
