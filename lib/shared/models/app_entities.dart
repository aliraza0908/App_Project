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
    this.authorRole = '',
    this.createdAt,
    this.editedAt,
    List<String>? likedBy,
    List<TComment>? commentDetails,
    this.impressions = 0,
    this.audience = 'anyone',
    this.scheduledAt,
    List<String>? pollOptions,
    Map<String, int>? pollVotes,
    Map<String, String>? reactions,
    this.eventAt,
    this.eventLocation = '',
  }) : pollOptions = pollOptions ?? [],
       pollVotes = pollVotes ?? {},
       reactions = reactions ?? {},
       comments = comments ?? [],
       likedBy = likedBy ?? [],
       commentDetails = commentDetails ?? [];
  final int id;
  String author, text, kind;

  /// Author's account role at publish time ('student' / 'client');
  /// empty on posts published before this field existed — feed
  /// filters then fall back to the author's live profile role.
  String authorRole;
  DateTime? createdAt;

  /// Set when the author edits the post; shown as "Edited".
  DateTime? editedAt;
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
  List<String> likedBy;
  List<TComment> commentDetails;

  /// Real feed impressions (posts/{id}.impressions): +1 once per
  /// viewer session from someone other than the author, rules-
  /// enforced. Feeds the author's private dashboard.
  int impressions;

  /// 'anyone' | 'connections' — connections-only posts are
  /// readable by the author + accepted connections (rules-held).
  String audience;

  /// Future publish time; feed + rules hide the post until then.
  DateTime? scheduledAt;

  /// Poll kind: options + votes {uid: optionIndex}.
  List<String> pollOptions;
  Map<String, int> pollVotes;

  /// Reactions {uid: type} (like/celebrate/support/love/
  /// insightful/funny); likedBy/likes stay in sync.
  Map<String, String> reactions;

  /// Event kind: when + where.
  DateTime? eventAt;
  String eventLocation;
}

/// One post comment with its author, for avatar + profile tap.
class TComment {
  const TComment({
    required this.author,
    required this.text,
    this.authorId,
    this.authorPhoto,
  });
  final String author, text;
  final String? authorId, authorPhoto;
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
    this.companyStatus = '',
    this.followers = 0,
    this.following = 0,
    this.profileViews = 0,
    this.endorsements = 0,
    this.completedOrders = 0,
    this.followingByMe = false,
    this.mutedByMe = false,
    this.premium = false,
    this.role = '',
    this.discoverable = true,
    this.about = '',
    this.headline = '',
    this.university = '',
    this.location = '',
    this.verificationNote = '',
    this.verificationMethod = '',
    this.company = '',
    this.businessType = '',
    this.industry = '',
    this.city = '',
    this.degree = '',
    this.rollNumber = '',
    this.studentCardUrl = '',
    this.studentCardPath = '',
    this.verificationRequestedAt,
    this.accountCreatedAt,
    this.email = '',
    this.cgpa,
    this.skillsText = '',
    this.companyId = '',
    this.companyName = '',
    this.companyRole = '',
    List<ProfileEntry>? education,
    List<ProfileEntry>? certificates,
    List<ProfileEntry>? achievements,
    List<ProfileEntry>? projects,
    List<ProfileEntry>? internships,
    this.coverUrl = '',
    this.username = '',
    this.openToWork = false,
    List<String>? openTo,
    this.openToNote = '',
    List<ProfileEntry>? services,
    List<ProfileEntry>? experience,
    List<String>? interests,
    this.contactPrivacy = 'connections',
    this.phone = '',
    this.showPhone = false,
    this.searchAppearances = 0,
    List<ProfileEntry>? featured,
    this.birthdayMonth,
    this.birthdayDay,
    this.showBirthday = false,
    this.affiliationChangedAt,
    this.lastActiveAt,
    this.connectionState = 'none',
  }) : featured = featured ?? [],
       openTo = openTo ?? [],
       services = services ?? [],
       experience = experience ?? [],
       interests = interests ?? [],
       education = education ?? [],
       certificates = certificates ?? [],
       achievements = achievements ?? [],
       projects = projects ?? [],
       internships = internships ?? [];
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
  String companyStatus;
  int followers;
  int following;
  int profileViews;
  int endorsements;
  int completedOrders;
  bool followingByMe;

  /// I follow this author but muted their follower notifications
  /// (follows/{me}_{uid}.muted).
  bool mutedByMe;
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
  String verificationMethod;
  String company, businessType, industry, city, degree;
  String rollNumber, email;

  /// Legacy public Cloudinary URL (pre-private-storage cards).
  /// Read-only: new cards never write this; admin UI marks it legacy.
  String studentCardUrl;

  /// Private Firebase Storage object path
  /// `student-cards/{uid}/card.<ext>` — not a URL, owner+admin read.
  String studentCardPath;

  /// When the current student-card request was submitted (admin
  /// queue is oldest-first); null for legacy accounts that never
  /// resubmitted since the field was added.
  DateTime? verificationRequestedAt;

  /// Account creation time (users/{uid}.createdAt), the queue
  /// fallback for legacy requests without a request timestamp.
  DateTime? accountCreatedAt;

  /// LinkedIn-style profile sections, stored as lists of
  /// {title, detail, year} maps on users/{uid}.
  List<ProfileEntry> education;
  List<ProfileEntry> certificates;
  List<ProfileEntry> achievements;

  /// Student CV fields (users/{uid}): optional CGPA (0-4), the real
  /// comma-separated skills string, project/internship entries and
  /// the self-declared company affiliation (company page uid + role).
  double? cgpa;
  String skillsText;
  List<ProfileEntry> projects;
  List<ProfileEntry> internships;
  String companyId, companyName, companyRole;

  /// LinkedIn-style profile fields (users/{uid}): cover banner,
  /// public username, Open-to-work state, services / experience
  /// sections, interest tags and contact-info privacy. Empty /
  /// false / 'connections' defaults mean "not set" — contact
  /// details are never public by default.
  String coverUrl;
  String username;
  bool openToWork;
  List<String> openTo;
  String openToNote;
  List<ProfileEntry> services;
  List<ProfileEntry> experience;
  List<String> interests;
  String contactPrivacy;
  String phone;
  bool showPhone;

  /// Denormalized counter: times this profile appeared in someone
  /// else's people search (moved +1 by the searcher, rules-held).
  int searchAppearances;

  /// Featured section entries (post/article/link/media).
  List<ProfileEntry> featured;

  /// Opt-in birthday (month/day only, never the year) for
  /// Network catch-up; shown only when [showBirthday] is true.
  int? birthdayMonth;
  int? birthdayDay;
  bool showBirthday;

  /// When the company affiliation last changed (job-change
  /// catch-up, 30-day window).
  DateTime? affiliationChangedAt;

  /// Real presence stamp (users/{uid}.lastActiveAt).
  DateTime? lastActiveAt;

  /// none | pending_sent | pending_received | connected
  /// (connections/{pairId} document; legacy relation = connected).
  String connectionState;

  /// "Flutter Intern at Micro X" or '' when not affiliated.
  String get affiliationLabel => companyName.trim().isEmpty
      ? ''
      : companyRole.trim().isEmpty
      ? companyName.trim()
      : '${companyRole.trim()} at ${companyName.trim()}';
  SellerLevel get sellerLevel =>
      sellerLevelFor(completedOrders, ratingAverage, ratingCount);
}

/// Thin alias so views read `member.sellerLevel` naturally.
SellerLevel sellerLevelFor(int completed, double avg, int count) => sellerLevel(
  completedOrders: completed,
  ratingAverage: avg,
  ratingCount: count,
);

/// One entry in a LinkedIn-style profile section (education,
/// certificates, achievements): a title plus optional detail
/// (institution / issuer / description) and year. Stored on
/// users/{uid} as a list of {title, detail, year} maps.
class ProfileEntry {
  const ProfileEntry({required this.title, this.detail = '', this.year = ''});
  final String title;
  final String detail;
  final String year;

  Map<String, dynamic> toMap() => {
    'title': title,
    'detail': detail,
    'year': year,
  };

  /// "BS Computer Science · COMSATS University · 2027" — only the
  /// parts the user actually filled in.
  String get subtitle =>
      [detail, year].where((x) => x.trim().isNotEmpty).join(' · ');
}

/// Reads a stored profile-section list; tolerates missing/legacy
/// shapes (plain strings become title-only entries) and drops blanks.
List<ProfileEntry> profileEntriesFrom(Object? raw) {
  if (raw is! List) return [];
  final out = <ProfileEntry>[];
  for (final item in raw) {
    if (item is Map) {
      final title = '${item['title'] ?? ''}'.trim();
      if (title.isEmpty) continue;
      out.add(
        ProfileEntry(
          title: title,
          detail: '${item['detail'] ?? ''}'.trim(),
          year: '${item['year'] ?? ''}'.trim(),
        ),
      );
    } else if (item is String && item.trim().isNotEmpty) {
      out.add(ProfileEntry(title: item.trim()));
    }
  }
  return out;
}

/// Edit-profile text form: one entry per line,
/// "Title | Detail | Year" (detail and year optional).
List<ProfileEntry> parseProfileEntries(String text) {
  final out = <ProfileEntry>[];
  for (final line in text.split('\n')) {
    final parts = line.split('|').map((e) => e.trim()).toList();
    if (parts.isEmpty || parts.first.isEmpty) continue;
    out.add(
      ProfileEntry(
        title: parts[0],
        detail: parts.length > 1 ? parts[1] : '',
        year: parts.length > 2 ? parts[2] : '',
      ),
    );
  }
  return out;
}

String formatProfileEntries(List<ProfileEntry> entries) => entries
    .map(
      (e) => [
        e.title,
        e.detail,
        e.year,
      ].where((x) => x.trim().isNotEmpty).join(' | '),
    )
    .join('\n');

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
    this.disputeStatus,
    this.disputeBy,
    this.disputeReason,
    this.disputeResolutionNote,
    this.cv = const {},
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

  /// Dispute state (see Application entity). Open = money frozen.
  String? disputeStatus;
  String? disputeBy;
  String? disputeReason;
  String? disputeResolutionNote;
  DateTime? submittedAt, verifiedAt;

  /// Profile-as-CV snapshot taken at apply time (see cvSnapshot).
  Map<String, dynamic> cv;
}

class TChat {
  TChat(
    this.text,
    this.mine,
    this.time, {
    this.docId,
    this.senderId,
    this.seenByOther = false,
    this.deleted = false,
    this.attachmentUrl,
    this.attachmentName,
    this.attachmentType,
    this.attachmentSize,
  });
  final String text, time;
  final bool mine;
  String? docId;
  String? senderId;

  /// Read receipt: the other participant has seen this message.
  bool seenByOther;

  /// Soft-deleted by its sender; [text] reads "Message deleted".
  bool deleted;
  String? attachmentUrl, attachmentName, attachmentType;
  int? attachmentSize;
  bool get hasAttachment => attachmentUrl != null && attachmentUrl!.isNotEmpty;
  bool get isPdf => attachmentType == 'pdf';
}

class TChatThread {
  TChatThread(
    this.docId,
    this.otherName,
    this.lastMessage, {
    this.otherUid,
    this.unreadCount = 0,
    this.blockedByMe = false,
    this.blocked = false,
    this.otherTyping = false,
  });
  final String docId;
  String otherName, lastMessage;
  String? otherUid;

  /// Exact unread count for me in this thread (inbox badge).
  int unreadCount;

  /// I blocked this person / a block exists in either direction.
  bool blockedByMe;
  bool blocked;

  /// Other participant typed in the last few seconds.
  bool otherTyping;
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
    this.postId = '',
    this.reason = '',
    this.status = 'pending',
  });
  final int id;
  final String topic;
  bool resolved;
  String? docId;
  String? reporterId;
  String targetType;
  String targetId;
  DateTime? createdAt;

  /// Post reports carry these explicitly (reports/{id}:
  /// reporterId, postId, reason, status, createdAt) so admin
  /// moderation can read them without parsing [topic].
  String postId;
  String reason;
  String status; // pending | resolved | dismissed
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
