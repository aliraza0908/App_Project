import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/interview.dart';

class InterviewModel extends Interview {
  const InterviewModel({
    super.id,
    required super.companyId,
    required super.companyName,
    required super.studentId,
    required super.studentName,
    required super.scheduledAt,
    super.status,
    super.requestedAt,
    super.statusBeforeRequest,
    super.cancelledBy,
    super.createdAt,
    super.updatedAt,
    super.reminderSentAt,
  });

  factory InterviewModel.fromMap(String id, Map<String, dynamic> data) =>
      InterviewModel(
        id: id,
        companyId: data['companyId'] as String? ?? '',
        companyName: data['companyName'] as String? ?? '',
        studentId: data['studentId'] as String? ?? '',
        studentName: data['studentName'] as String? ?? '',
        scheduledAt: _requiredDate(data['scheduledAt'], 'scheduledAt'),
        status: data['status'] as String? ?? InterviewStatus.invited,
        requestedAt: _date(data['requestedAt']),
        statusBeforeRequest: data['statusBeforeRequest'] as String?,
        cancelledBy: data['cancelledBy'] as String?,
        createdAt: _date(data['createdAt']),
        updatedAt: _date(data['updatedAt']),
        reminderSentAt: _date(data['reminderSentAt']),
      );

  Map<String, dynamic> toMap() => {
    'companyId': companyId,
    'companyName': companyName,
    'studentId': studentId,
    'studentName': studentName,
    'scheduledAt': Timestamp.fromDate(scheduledAt.toUtc()),
    'status': status,
    'requestedAt': _timestamp(requestedAt),
    'statusBeforeRequest': statusBeforeRequest,
    'cancelledBy': cancelledBy,
    'createdAt': _timestamp(createdAt),
    'updatedAt': _timestamp(updatedAt),
    'reminderSentAt': _timestamp(reminderSentAt),
  };

  static DateTime? _date(Object? value) {
    if (value is Timestamp) return value.toDate().toUtc();
    if (value is DateTime) return value.toUtc();
    return null;
  }

  static DateTime _requiredDate(Object? value, String field) =>
      _date(value) ??
      (throw FormatException('Interview $field must be a Firestore timestamp.'));

  static Timestamp? _timestamp(DateTime? value) =>
      value == null ? null : Timestamp.fromDate(value.toUtc());
}
