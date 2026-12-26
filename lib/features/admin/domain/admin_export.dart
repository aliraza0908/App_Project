import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Pure-Dart export + filtering for the admin data center.
///
/// Input rows are plain document maps (the UI normalizes Firestore
/// Timestamps to ISO strings first), so this file has no Firebase
/// dependency and is unit-tested directly.
///
/// Privacy contract:
/// - Column whitelists only. Student-card fields (`studentCardUrl`,
///   `studentCardPath`) are never exported, in any mode.
/// - Payment secrets (TID, payer number, screenshot, application
///   message/CV) are never exported either — they stay on the
///   transaction-monitoring screen.
/// - Anonymized mode replaces direct identifiers (uid, name, email,
///   roll number, applicant/owner ids and names) with a
///   salted-by-prefix SHA-256 hash so rows still join across
///   datasets without revealing who they are. The phone column is
///   dropped entirely in anonymized mode (same as web).

/// SHA-256 hash of one identifier, truncated for readability.
/// Empty stays empty so missing data is not disguised as a value.
String anonymizeValue(Object? value) {
  final text = '${value ?? ''}'.trim().toLowerCase();
  if (text.isEmpty) return '';
  final digest = sha256.convert(utf8.encode('talaash-admin-export:$text'));
  return 'sha256:${digest.toString().substring(0, 16)}';
}

/// RFC-4180-style CSV cell escaping.
String csvEscape(Object? value) {
  final text = '${value ?? ''}';
  if (text.contains(',') ||
      text.contains('"') ||
      text.contains('\n') ||
      text.contains('\r')) {
    return '"${text.replaceAll('"', '""')}"';
  }
  return text;
}

/// Builds CSV text from ordered [columns] and string-valued [rows].
String toCsv(List<String> columns, List<Map<String, String>> rows) {
  final buffer = StringBuffer()..writeln(columns.map(csvEscape).join(','));
  for (final row in rows) {
    buffer.writeln(columns.map((c) => csvEscape(row[c] ?? '')).join(','));
  }
  return buffer.toString();
}

/// Pretty JSON array of the same rows.
String toJsonExport(List<Map<String, String>> rows) =>
    const JsonEncoder.withIndent('  ').convert(rows);

String _s(Map<String, dynamic> doc, String key) {
  final value = doc[key];
  if (value == null) return '';
  if (value is bool) return value ? 'true' : 'false';
  if (value is DateTime) return value.toUtc().toIso8601String();
  if (value is List) return value.join('; ');
  return '$value';
}

String _id(Map<String, dynamic> doc, bool anonymized) {
  final id = _s(doc, '_id').isNotEmpty ? _s(doc, '_id') : _s(doc, 'uid');
  return anonymized ? anonymizeValue(id) : id;
}

String _maybeHash(String value, bool anonymized) =>
    anonymized ? anonymizeValue(value) : value;

/// Export columns for the users dataset (whitelist — no card data).
const userExportColumns = [
  'uid',
  'name',
  'email',
  'phone',
  'showPhone',
  'role',
  'university',
  'degree',
  'semester',
  'rollNumber',
  'verificationMethod',
  'verificationStatus',
  'verified',
  'company',
  'companyStatus',
  'city',
  'cgpa',
  'skills',
  'banned',
  'accountStatus',
  'createdAt',
];

List<Map<String, String>> userExportRows(
  List<Map<String, dynamic>> users, {
  required bool anonymized,
}) => [
  for (final u in users)
    {
      'uid': _id(u, anonymized),
      'name': _maybeHash(_s(u, 'name'), anonymized),
      'email': _maybeHash(_s(u, 'email'), anonymized),
      if (!anonymized) 'phone': _s(u, 'phone'),
      'showPhone': _s(u, 'showPhone'),
      'role': _s(u, 'role'),
      'university': _s(u, 'university'),
      'degree': _s(u, 'degree'),
      'semester': _s(u, 'semester'),
      'rollNumber': _maybeHash(_s(u, 'rollNumber'), anonymized),
      'verificationMethod': _s(u, 'verificationMethod'),
      'verificationStatus': _s(u, 'verificationStatus'),
      'verified': _s(u, 'verified'),
      'company': _s(u, 'company'),
      'companyStatus': _s(u, 'companyStatus'),
      'city': _s(u, 'city'),
      'cgpa': _s(u, 'cgpa'),
      'skills': _s(u, 'skills'),
      'banned': _s(u, 'banned'),
      'accountStatus': _s(u, 'accountStatus'),
      'createdAt': _s(u, 'createdAt'),
    },
];

/// Export columns for applications (who applied where, and status).
/// Message, CV, TID and payer details are deliberately excluded.
const applicationExportColumns = [
  'id',
  'targetType',
  'targetId',
  'targetTitle',
  'applicantId',
  'applicantName',
  'ownerId',
  'status',
  'paymentStatus',
  'amount',
  'createdAt',
];

List<Map<String, String>> applicationExportRows(
  List<Map<String, dynamic>> applications, {
  required bool anonymized,
}) => [
  for (final a in applications)
    {
      'id': _id(a, anonymized),
      'targetType': _s(a, 'targetType'),
      'targetId': _s(a, 'targetId'),
      'targetTitle': _s(a, 'targetTitle'),
      'applicantId': _maybeHash(_s(a, 'applicantId'), anonymized),
      'applicantName': _maybeHash(_s(a, 'applicantName'), anonymized),
      'ownerId': _maybeHash(_s(a, 'ownerId'), anonymized),
      'status': _s(a, 'status'),
      'paymentStatus': _s(a, 'paymentStatus'),
      'amount': _s(a, 'amount'),
      'createdAt': _s(a, 'createdAt'),
    },
];

/// Export columns for opportunities (poster, status, deadline).
const opportunityExportColumns = [
  'id',
  'type',
  'title',
  'organization',
  'ownerId',
  'ownerName',
  'status',
  'deadline',
  'city',
  'province',
  'fee',
  'applicationsCount',
  'postedByAdmin',
  'createdAt',
];

List<Map<String, String>> opportunityExportRows(
  List<Map<String, dynamic>> opportunities, {
  required bool anonymized,
}) => [
  for (final o in opportunities)
    {
      'id': _id(o, anonymized),
      'type': _s(o, 'type'),
      'title': _s(o, 'title'),
      'organization': _s(o, 'organization'),
      'ownerId': _maybeHash(_s(o, 'ownerId'), anonymized),
      'ownerName': _maybeHash(_s(o, 'ownerName'), anonymized),
      'status': _s(o, 'status'),
      'deadline': _s(o, 'deadline'),
      'city': _s(o, 'city'),
      'province': _s(o, 'province'),
      'fee': _s(o, 'fee'),
      'applicationsCount': _s(o, 'applicationsCount'),
      'postedByAdmin': _s(o, 'postedByAdmin'),
      'createdAt': _s(o, 'createdAt'),
    },
];

/// One exportable dataset: name, columns and built rows.
class AdminDataset {
  const AdminDataset(this.name, this.columns, this.rows);
  final String name;
  final List<String> columns;
  final List<Map<String, String>> rows;

  String render(String format) =>
      format == 'json' ? toJsonExport(rows) : toCsv(columns, rows);
}

/// Builds the named dataset ('users' | 'applications' |
/// 'opportunities') from raw document maps.
AdminDataset buildDataset(
  String name,
  List<Map<String, dynamic>> docs, {
  required bool anonymized,
}) => switch (name) {
  'applications' => AdminDataset(
    name,
    applicationExportColumns,
    applicationExportRows(docs, anonymized: anonymized),
  ),
  'opportunities' => AdminDataset(
    name,
    opportunityExportColumns,
    opportunityExportRows(docs, anonymized: anonymized),
  ),
  _ => AdminDataset(
    'users',
    anonymized
        ? userExportColumns.where((c) => c != 'phone').toList()
        : userExportColumns,
    userExportRows(docs, anonymized: anonymized),
  ),
};

/// Admin user search: free text over name/email/phone/institute/
/// roll/company plus exact role and verification/company status
/// filters ('All' or '' disables a filter).
List<Map<String, dynamic>> filterUsers(
  List<Map<String, dynamic>> users, {
  String query = '',
  String role = 'All',
  String status = 'All',
}) {
  final q = query.trim().toLowerCase();
  bool matchesQuery(Map<String, dynamic> u) {
    if (q.isEmpty) return true;
    for (final key in [
      'name',
      'email',
      'phone',
      'university',
      'rollNumber',
      'company',
      'city',
      'degree',
    ]) {
      if (_s(u, key).toLowerCase().contains(q)) return true;
    }
    return false;
  }

  bool matchesStatus(Map<String, dynamic> u) {
    if (status.isEmpty || status == 'All') return true;
    return _s(u, 'verificationStatus') == status ||
        _s(u, 'companyStatus') == status ||
        (status == 'banned' &&
            (u['banned'] == true || _s(u, 'accountStatus') == 'banned'));
  }

  return [
    for (final u in users)
      if (matchesQuery(u) &&
          (role.isEmpty || role == 'All' || _s(u, 'role') == role) &&
          matchesStatus(u))
        u,
  ];
}

/// Value counts for one field, e.g. users by role. Missing values
/// count under '(none)' so totals always add up.
Map<String, int> countBy(List<Map<String, dynamic>> docs, String field) {
  final counts = <String, int>{};
  for (final doc in docs) {
    final key = _s(doc, field).isEmpty ? '(none)' : _s(doc, field);
    counts[key] = (counts[key] ?? 0) + 1;
  }
  return counts;
}
