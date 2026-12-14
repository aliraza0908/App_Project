import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/application.dart';

/// Data model (DTO) for applications/{id} documents.
class ApplicationModel extends Application {
  const ApplicationModel({
    super.id,
    required super.targetType,
    required super.targetId,
    required super.targetTitle,
    required super.applicantId,
    required super.applicantName,
    required super.ownerId,
    required super.message,
    super.status,
    super.paymentStatus,
    super.amount,
    super.createdAt,
  });

  factory ApplicationModel.fromEntity(Application a) => ApplicationModel(
        id: a.id,
        targetType: a.targetType,
        targetId: a.targetId,
        targetTitle: a.targetTitle,
        applicantId: a.applicantId,
        applicantName: a.applicantName,
        ownerId: a.ownerId,
        message: a.message,
        status: a.status,
        paymentStatus: a.paymentStatus,
        amount: a.amount,
        createdAt: a.createdAt,
      );

  Map<String, dynamic> toMap() => {
        'targetType': targetType,
        'targetId': targetId,
        'targetTitle': targetTitle,
        'applicantId': applicantId,
        'applicantName': applicantName,
        'ownerId': ownerId,
        'message': message,
        'status': status,
        'paymentStatus': paymentStatus,
        'amount': amount,
      };

  factory ApplicationModel.fromMap(String id, Map<String, dynamic> map) => ApplicationModel(
        id: id,
        targetType: map['targetType'] as String? ?? 'project',
        targetId: map['targetId'] as String? ?? '',
        targetTitle: map['targetTitle'] as String? ?? '',
        applicantId: map['applicantId'] as String? ?? '',
        applicantName: map['applicantName'] as String? ?? '',
        ownerId: map['ownerId'] as String? ?? '',
        message: map['message'] as String? ?? '',
        status: map['status'] as String? ?? 'Pending',
        paymentStatus: map['paymentStatus'] as String? ?? 'pending',
        amount: (map['amount'] as num?)?.toInt() ?? 0,
        createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      );
}
