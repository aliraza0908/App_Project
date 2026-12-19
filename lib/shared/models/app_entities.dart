import 'dart:typed_data';

/// Presentation entities for the secondary features. Each carries the
/// Firestore document id ([docId]) and owner id next to the int [id]
/// the existing views key on. Lists start EMPTY — real data is hydrated
/// from Firestore after sign-in; there is no seeded/demo content.
class TPost {
  TPost(this.id, this.author, this.text, {this.kind = 'Update', this.likes = 0, this.liked = false, this.saved = false, List<String>? comments, this.mediaBytes, this.mediaName, this.mediaUrl, this.docId, this.ownerId}) : comments = comments ?? [];
  final int id;
  String author, text, kind;
  int likes;
  bool liked, saved;
  final List<String> comments;
  Uint8List? mediaBytes;
  String? mediaName;
  String? mediaUrl;
  String? docId;
  String? ownerId;
}
class TGig {
  TGig(this.id, this.title, this.category, this.price, this.description, this.owner, {this.saved = false, this.docId, this.ownerId, this.imageUrl});
  final int id;
  String title, category, description, owner;
  int price;
  bool saved;
  String? docId;
  String? ownerId;
  String? imageUrl;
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
  TMember(this.id, this.name, this.skill, this.semester, this.rate, {this.connected = false, this.shortlisted = false, this.blocked = false, this.uid, this.photoUrl, this.ratingAverage = 0, this.ratingCount = 0, this.verified = false, this.verificationStatus = 'none'});
  final int id;
  String name, skill;
  int semester, rate;
  bool connected, shortlisted, blocked;
  String? uid;
  String? photoUrl;
  double ratingAverage;
  int ratingCount;
  bool verified;
  String verificationStatus;
}
class TApplication {
  TApplication(this.projectId, this.memberId, this.message, {this.status = 'Pending', this.docId, this.targetType = 'project', this.targetTitle = '', this.applicantId, this.ownerId, this.applicantName = '', this.paymentStatus = 'pending', this.amount = 0, this.paymentMethod, this.paymentNumber, this.tid, this.screenshotUrl, this.submittedBy, this.submittedAt, this.verifiedBy, this.verifiedAt, this.rejectionNote});
  final int projectId, memberId;
  final String message;
  String status;
  String? docId;
  String targetType;
  String targetTitle;
  String? applicantId;
  String? ownerId;
  String applicantName;
  /// Escrow state: pending -> pending_verification -> funded ->
  /// released (or refunded); admin reject goes back to pending.
  String paymentStatus;
  int amount;
  /// Manual JazzCash/Easypaisa proof fields (null until submitted).
  String? paymentMethod, paymentNumber, tid, screenshotUrl;
  String? submittedBy, verifiedBy, rejectionNote;
  DateTime? submittedAt, verifiedAt;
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


class TReview {
  TReview({required this.id, required this.applicationId, required this.reviewerId,
      required this.revieweeId, required this.rating, required this.text,
      this.reviewerName = ''});
  final String id, applicationId, reviewerId, revieweeId, text, reviewerName;
  final int rating;
}
