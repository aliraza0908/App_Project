/// Domain entity: one application to a gig or a project.
class Application {
  const Application({
    this.id = '',
    required this.targetType, // gig | project
    required this.targetId,
    required this.targetTitle,
    required this.applicantId,
    required this.applicantName,
    required this.ownerId,
    required this.message,
    this.status = 'Pending',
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
    this.createdAt,
    this.packageName = '',
    this.packagePrice = 0,
    this.disputeStatus,
    this.disputeBy,
    this.disputeReason,
    this.disputeResolutionNote,
    this.cv = const {},
  });
  final String id;
  final String targetType;
  final String targetId;
  final String targetTitle;
  final String applicantId;
  final String applicantName;
  final String ownerId;
  final String message;
  final String status;

  /// Escrow: pending -> pending_verification -> funded ->
  /// released / refunded (reject: pending_verification -> pending).
  final String paymentStatus;
  final int amount;

  /// Manual JazzCash/Easypaisa proof (null until a TID is submitted).
  final String? paymentMethod; // jazzcash | easypaisa
  final String? paymentNumber; // number shown to the payer
  final String? tid; // transaction id submitted by the payer
  final String? screenshotUrl; // optional payment screenshot
  final String? submittedBy; // payer uid
  final DateTime? submittedAt;
  final String? verifiedBy; // admin uid (verify or reject)
  final DateTime? verifiedAt;
  final String? rejectionNote; // set when admin rejects
  final DateTime? createdAt;

  /// Chosen gig package (Basic/Standard/Premium); empty for projects.
  final String packageName;
  final int packagePrice;

  /// Dispute: null -> open -> resolved_release / resolved_refund /
  /// resolved_keep. While open, escrow money is frozen.
  final String? disputeStatus;
  final String? disputeBy;
  final String? disputeReason;
  final String? disputeResolutionNote;

  /// Profile-as-CV snapshot at apply time (name, university, degree,
  /// semester, cgpa, skills, projects, internships, affiliation).
  final Map<String, dynamic> cv;
}
