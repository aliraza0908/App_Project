import 'dart:typed_data';

/// Presentation entities for the secondary features. Each carries the
/// Firestore document id ([docId]) and owner id next to the int [id]
/// the existing views key on. Lists start EMPTY — real data is hydrated
/// from Firestore after sign-in; there is no seeded/demo content.
class TPost {
  TPost(this.id, this.author, this.text, {this.kind = 'Update', this.likes = 0, this.liked = false, this.saved = false, List<String>? comments, this.mediaBytes, this.mediaName, this.docId, this.ownerId}) : comments = comments ?? [];
  final int id;
  String author, text, kind;
  int likes;
  bool liked, saved;
  final List<String> comments;
  Uint8List? mediaBytes;
  String? mediaName;
  String? docId;
  String? ownerId;
}
class TGig {
  TGig(this.id, this.title, this.category, this.price, this.description, this.owner, {this.saved = false, this.docId, this.ownerId});
  final int id;
  String title, category, description, owner;
  int price;
  bool saved;
  String? docId;
  String? ownerId;
}
class TProject {
  TProject(this.id, this.title, this.category, this.budget, this.description, this.client, {this.status = 'Open', this.docId, this.ownerId});
  final int id;
  String title, category, description, client, status;
  int budget;
  String? docId;
  String? ownerId;
}
class TMember {
  TMember(this.id, this.name, this.skill, this.semester, this.rate, {this.connected = false, this.shortlisted = false, this.blocked = false, this.uid});
  final int id;
  String name, skill;
  int semester, rate;
  bool connected, shortlisted, blocked;
  String? uid;
}
class TApplication {
  TApplication(this.projectId, this.memberId, this.message, {this.status = 'Pending', this.docId, this.targetType = 'project', this.targetTitle = '', this.applicantId, this.ownerId});
  final int projectId, memberId;
  final String message;
  String status;
  String? docId;
  String targetType;
  String targetTitle;
  String? applicantId;
  String? ownerId;
}
class TChat {
  TChat(this.text, this.mine, this.time, {this.docId, this.senderId});
  final String text, time;
  final bool mine;
  String? docId;
  String? senderId;
}
class TChatThread {
  TChatThread(this.docId, this.otherName, this.lastMessage, {this.otherUid});
  final String docId;
  String otherName, lastMessage;
  String? otherUid;
}
class TReport {
  TReport(this.id, this.topic, {this.resolved = false, this.docId, this.reporterId});
  final int id;
  final String topic;
  bool resolved;
  String? docId;
  String? reporterId;
}

