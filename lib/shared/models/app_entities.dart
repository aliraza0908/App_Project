import 'dart:typed_data';
import '../../features/product/domain/product_logic.dart';

export '../../features/product/domain/product_logic.dart'
    show GigPackage, SellerLevel, SellerLevelLabel;

/// Presentation entities for the secondary features. Each carries the
/// Firestore document id ([docId]) and owner id next to the int [id]
/// the existing views key on. Lists start EMPTY — real data is hydrated
/// from Firestore after sign-in; there is no seeded/demo content.
class TPost {
  TPost(
    this.id,
    this.author,
    this.text, {
    this.kind = 'Update',
    this.likes = 0,
    this.liked = false,
    this.saved = false,
    List<String>? comments,
    this.mediaBytes,
    this.mediaName,
    this.mediaUrl,
    this.docId,
    this.ownerId,
    this.reposts = 0,
    this.repostOf,
    this.originalAuthor,
  }) : comments = comments ?? [];
  final int id;
  String author, text, kind;
  int likes;
  int reposts;
  String? repostOf;
  String? originalAuthor;
  bool liked, saved;
  final List<String> comments;
  Uint8List? mediaBytes;
  String? mediaName;
  String? mediaUrl;
  String? docId;
  String? ownerId;
}

class TGig {
  TGig(
    this.id,
    this.title,
    this.category,
    this.price,
    this.description,
    this.owner, {
    this.saved = false,
    this.docId,
    this.ownerId,
    this.imageUrl,
    this.deliveryDays = 3,
    List<GigPackage>? packages,
    this.views = 0,
    this.applicationsCount = 0,
    this.savesCount = 0,
  }) : packages = packages ?? defaultPackages(price, deliveryDays);
  final int id;
  String title, category, description, owner;
  int price;
  int deliveryDays;
  List<GigPackage> packages;
  int views;
  int applicationsCount;
  int savesCount;
  bool saved;
  String? docId;
  String? ownerId;
  String? imageUrl;
}

class TProject {
  TProject(
    this.id,
    this.title,
    this.category,
    this.budget,
    this.description,
    this.client, {
    this.status = 'Open',
    this.docId,
    this.ownerId,
  });
  final int id;
  String title, category, description, client, status;
  int budget;
  String? docId;
  String? ownerId;
}

class TMember {
  TMember(
    this.id,
    this.name,
    this.skill,
    this.semester,
    this.rate, {
    this.connected = false,
    this.shortlisted = false,
    this.blocked = false,
    this.uid,
    this.photoUrl,
    this.ratingAverage = 0,
    this.ratingCount = 0,
    this.verified = false,
    this.verificationStatus = 'none',
    this.followers = 0,
    this.following = 0,
    this.profileViews = 0,
    this.endorsements = 0,
    this.completedOrders = 0,
    this.followingByMe = false,
    this.premium = false,
    this.role = '',
    this.discoverable = true,
    this.about = '',
    this.headline = '',
    this.university = '',
    this.location = '',
    this.verificationNote = '',
  });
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
  int followers;
  int following;
  int profileViews;
  int endorsements;
  int completedOrders;
  bool followingByMe;
  bool premium;

  /// Real profile fields (users/{uid}); empty/true defaults mean
  /// "not loaded yet" — discovery screens merge the live user
  /// documents before filtering on role/discoverable.
  String role;
  bool discoverable;
  String about;
  String headline;
  String university;
  String location;
  String verificationNote;
  SellerLevel get sellerLevel =>
      sellerLevelFor(completedOrders, ratingAverage, ratingCount);
}

/// Thin alias so views read `member.sellerLevel` naturally.
SellerLevel sellerLevelFor(int completed, double avg, int count) => sellerLevel(
  completedOrders: completed,
  ratingAverage: avg,
  ratingCount: count,
);

class TApplication {
  TApplication(
    this.projectId,
    this.memberId,
    this.message, {
    this.status = 'Pending',
    this.docId,
    this.targetType = 'project',
    this.targetTitle = '',
    this.applicantId,
    this.ownerId,
    this.applicantName = '',
    this.paymentStatus = 'pending',
    this.amount = 0,
    this.paymentMethod,
    this.paymentNumber,
    this.tid,
    this.screenshotUrl,
    this.submittedBy,
    this.submittedAt,
    this.verifiedBy,
    this.verifiedAt,
    this.rejectionNote,
    this.packageName = '',
    this.packagePrice = 0,
  });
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
  String packageName;
  int packagePrice;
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
  TReport(
    this.id,
    this.topic, {
    this.resolved = false,
    this.docId,
    this.reporterId,
    this.targetType = '',
    this.targetId = '',
    this.createdAt,
  });
  final int id;
  final String topic;
  bool resolved;
  String? docId;
  String? reporterId;
  String targetType;
  String targetId;
  DateTime? createdAt;
}

class TReview {
  TReview({
    required this.id,
    required this.applicationId,
    required this.reviewerId,
    required this.revieweeId,
    required this.rating,
    required this.text,
    this.reviewerName = '',
  });
  final String id, applicationId, reviewerId, revieweeId, text, reviewerName;
  final int rating;
}

/// Teacher endorsement of one student skill.
class TEndorsement {
  TEndorsement({
    this.docId,
    required this.studentId,
    required this.studentName,
    required this.skill,
    required this.endorserId,
    required this.endorserName,
    this.status = 'pending',
    this.note = '',
  });
  String? docId;
  final String studentId, studentName, skill, endorserId, endorserName;
  String status; // pending | approved | declined
  String note;
}

/// One milestone inside an order (application).
class TMilestone {
  TMilestone({
    this.docId,
    required this.applicationId,
    required this.title,
    this.status = 'proposed',
    required this.proposedBy,
    this.proposedByName = '',
  });
  String? docId;
  final String applicationId, title, proposedBy, proposedByName;
  String status; // proposed | accepted | completed | declined
}

/// Premium subscription bought by manual JazzCash/Easypaisa payment,
/// activated by an admin after TID verification (escrow pattern).
class TPremiumSubscription {
  TPremiumSubscription({
    this.docId,
    required this.userId,
    required this.planId,
    required this.amount,
    this.status = 'pending_payment',
    this.paymentMethod,
    this.tid,
    this.screenshotUrl,
    this.activatedAt,
    this.expiresAt,
    this.rejectionNote,
  });
  String? docId;
  final String userId, planId;
  final int amount;
  String status; // pending_payment | pending_verification | active | expired
  String? paymentMethod, tid, screenshotUrl, rejectionNote;
  DateTime? activatedAt, expiresAt;
  bool get isActive => isPremiumActive(status, expiresAt, DateTime.now());
}
