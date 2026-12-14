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
    this.createdAt,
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
  /// Escrow: pending -> funded -> released / refunded.
  final String paymentStatus;
  final int amount;
  final DateTime? createdAt;
}
