import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../data/firestore_base.dart';
import '../domain/opportunity.dart';

/// opportunities/{id} + opportunity applications (applications/{id}
/// with targetType 'opportunity', amount 0, paymentStatus
/// 'not_applicable' — applying never involves escrow or a fee).
///
/// Fake protection is enforced here AND in firestore.rules:
/// company posts are created `pending` and only an admin can approve
/// them; the public query only ever asks for `approved` documents,
/// and expired ones are filtered out before display.
class OpportunityRepository extends FirestoreRepository {
  CollectionReference<Map<String, dynamic>> get _col =>
      db.collection('opportunities');
  CollectionReference<Map<String, dynamic>> get _applications =>
      db.collection('applications');

  Opportunity _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = {...?doc.data()};
    for (final key in ['deadline', 'verifiedAt', 'createdAt']) {
      final value = data[key];
      if (value is Timestamp) data[key] = value.toDate();
    }
    return Opportunity.fromMap(doc.id, data);
  }

  List<Opportunity> _sorted(QuerySnapshot<Map<String, dynamic>> snap) {
    final list = snap.docs.map(_fromDoc).toList()
      ..sort((a, b) => a.deadline.compareTo(b.deadline));
    return list;
  }

  /// Public list source: approved only. Expired items are removed
  /// by [publicOpportunities] before display (auto-hide).
  Stream<List<Opportunity>> watchApproved() => _col
      .where('status', isEqualTo: 'approved')
      .limit(100)
      .snapshots()
      .map(_sorted);

  /// One opportunity, live (detail screen). Rules allow reading it
  /// when approved, or by its owner / an admin in any state.
  Stream<Opportunity?> watchOne(String id) =>
      _col.doc(id).snapshots().map((doc) => doc.exists ? _fromDoc(doc) : null);

  /// My posted opportunities in every state (company view, incl.
  /// pending/rejected/expired with their badges).
  Stream<List<Opportunity>> watchMine(String ownerId) =>
      _col.where('ownerId', isEqualTo: ownerId).snapshots().map(_sorted);

  /// Admin moderation queue: everything, pending first.
  Stream<List<Opportunity>> watchAllForAdmin() => _col.snapshots().map((snap) {
    final list = snap.docs.map(_fromDoc).toList()
      ..sort((a, b) {
        int rank(Opportunity o) => switch (o.status) {
          'pending' => 0,
          'approved' => 1,
          'rejected' => 2,
          _ => 3,
        };
        final byStatus = rank(a).compareTo(rank(b));
        return byStatus != 0 ? byStatus : a.deadline.compareTo(b.deadline);
      });
    return list;
  });

  Map<String, dynamic> _payload({
    required String type,
    required String title,
    required String organization,
    required String description,
    required DateTime deadline,
    required String ownerId,
    required String ownerName,
    required String status,
    String city = '',
    String province = '',
    int fee = 0,
    String externalUrl = '',
    String sourceUrl = '',
    String eligibilityGender = 'all',
    String eligibilityProvince = '',
    String eligibilityCity = '',
    double? minCgpa,
    List<String> eligibleDegrees = const [],
    int minSemester = 0,
    int maxSemester = 0,
    bool postedByAdmin = false,
  }) => {
    'type': type,
    'title': title.trim(),
    'organization': organization.trim(),
    'description': description.trim(),
    'deadline': Timestamp.fromDate(deadline),
    'ownerId': ownerId,
    'ownerName': ownerName.trim(),
    'status': status,
    'city': city.trim(),
    'province': province.trim(),
    'fee': fee,
    'externalUrl': externalUrl.trim(),
    'sourceUrl': sourceUrl.trim(),
    'eligibilityGender': eligibilityGender,
    'eligibilityProvince': eligibilityProvince.trim(),
    'eligibilityCity': eligibilityCity.trim(),
    'minCgpa': minCgpa,
    'eligibleDegrees': [
      for (final d in eligibleDegrees)
        if (d.trim().isNotEmpty) d.trim(),
    ],
    'minSemester': minSemester,
    'maxSemester': maxSemester,
    'applicationsCount': 0,
    'postedByAdmin': postedByAdmin,
    'verifiedBy': '',
    'rejectionReason': '',
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };

  String? _validate({
    required String type,
    required String title,
    required String organization,
    required String description,
    required DateTime deadline,
    required int fee,
    required String externalUrl,
    required String sourceUrl,
    required bool adminVerified,
    required String eligibilityGender,
    required String eligibilityProvince,
    required double? minCgpa,
    required int minSemester,
    required int maxSemester,
  }) => validateOpportunity(
    type: type,
    title: title,
    organization: organization,
    description: description,
    deadline: deadline,
    fee: fee,
    externalUrl: externalUrl,
    sourceUrl: sourceUrl,
    adminVerified: adminVerified,
    eligibilityGender: eligibilityGender,
    eligibilityProvince: eligibilityProvince,
    minCgpa: minCgpa,
    minSemester: minSemester,
    maxSemester: maxSemester,
  );

  /// Company post: always `pending` — invisible to students until
  /// an admin approves it. Throws [StateError] with the validation
  /// message when the post breaks a safeguard (e.g. a fee on an
  /// internship, or a missing/past deadline).
  Future<String> createCompanyOpportunity({
    required String type,
    required String title,
    required String organization,
    required String description,
    required DateTime deadline,
    required String ownerId,
    required String ownerName,
    String city = '',
    String province = '',
    int fee = 0,
    String externalUrl = '',
    String sourceUrl = '',
    String eligibilityGender = 'all',
    String eligibilityProvince = '',
    String eligibilityCity = '',
    double? minCgpa,
    List<String> eligibleDegrees = const [],
    int minSemester = 0,
    int maxSemester = 0,
  }) async {
    final error = _validate(
      type: type,
      title: title,
      organization: organization,
      description: description,
      deadline: deadline,
      fee: fee,
      externalUrl: externalUrl,
      sourceUrl: sourceUrl,
      adminVerified: false,
      eligibilityGender: eligibilityGender,
      eligibilityProvince: eligibilityProvince,
      minCgpa: minCgpa,
      minSemester: minSemester,
      maxSemester: maxSemester,
    );
    if (error != null) throw StateError(error);
    final ref = await _col.add(
      _payload(
        type: type,
        title: title,
        organization: organization,
        description: description,
        deadline: deadline,
        ownerId: ownerId,
        ownerName: ownerName,
        status: 'pending',
        city: city,
        province: province,
        fee: fee,
        externalUrl: externalUrl,
        sourceUrl: sourceUrl,
        eligibilityGender: eligibilityGender,
        eligibilityProvince: eligibilityProvince,
        eligibilityCity: eligibilityCity,
        minCgpa: minCgpa,
        eligibleDegrees: eligibleDegrees,
        minSemester: minSemester,
        maxSemester: maxSemester,
      ),
    );
    return ref.id;
  }

  /// Admin adds a real, verified opportunity manually: source link
  /// required, verified date stamped now, public immediately.
  /// There is no seed/demo data — only what an admin enters here.
  Future<String> createAdminVerifiedOpportunity({
    required String type,
    required String title,
    required String organization,
    required String description,
    required DateTime deadline,
    required String adminId,
    required String adminName,
    required String sourceUrl,
    String city = '',
    String province = '',
    int fee = 0,
    String externalUrl = '',
    String eligibilityGender = 'all',
    String eligibilityProvince = '',
    String eligibilityCity = '',
    double? minCgpa,
    List<String> eligibleDegrees = const [],
    int minSemester = 0,
    int maxSemester = 0,
  }) async {
    final error = _validate(
      type: type,
      title: title,
      organization: organization,
      description: description,
      deadline: deadline,
      fee: fee,
      externalUrl: externalUrl,
      sourceUrl: sourceUrl,
      adminVerified: true,
      eligibilityGender: eligibilityGender,
      eligibilityProvince: eligibilityProvince,
      minCgpa: minCgpa,
      minSemester: minSemester,
      maxSemester: maxSemester,
    );
    if (error != null) throw StateError(error);
    final ref = await _col.add({
      ..._payload(
        type: type,
        title: title,
        organization: organization,
        description: description,
        deadline: deadline,
        ownerId: adminId,
        ownerName: adminName,
        status: 'approved',
        city: city,
        province: province,
        fee: fee,
        externalUrl: externalUrl,
        sourceUrl: sourceUrl,
        eligibilityGender: eligibilityGender,
        eligibilityProvince: eligibilityProvince,
        eligibilityCity: eligibilityCity,
        minCgpa: minCgpa,
        eligibleDegrees: eligibleDegrees,
        minSemester: minSemester,
        maxSemester: maxSemester,
        postedByAdmin: true,
      ),
      'verifiedBy': adminId,
      'verifiedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Admin decision: approve (public + verified stamp), reject with
  /// a reason the poster can read, or remove a live listing.
  Future<void> moderate({
    required String id,
    required String adminId,
    required String status, // approved | rejected | removed
    String reason = '',
  }) => _col.doc(id).update({
    'status': status,
    'reviewedBy': adminId,
    'reviewedAt': FieldValue.serverTimestamp(),
    'rejectionReason': status == 'approved' ? '' : reason.trim(),
    if (status == 'approved') 'verifiedBy': adminId,
    if (status == 'approved') 'verifiedAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  /// Owner withdraws their own listing (any state) or admin deletes.
  Future<void> deleteOpportunity(String id) => _col.doc(id).delete();

  /// Report a suspicious opportunity (reports/{id}, admin queue).
  Future<String> reportOpportunity({
    required String reporterId,
    required Opportunity opportunity,
    required String reason,
  }) async {
    final clean = reason.trim();
    final topic = 'Opportunity report: ${opportunity.title} — $clean';
    final ref = await db.collection('reports').add({
      'reporterId': reporterId,
      'topic': topic.length <= 300 ? topic : topic.substring(0, 300),
      'targetType': 'opportunity',
      'targetId': opportunity.id,
      'reason': clean,
      'status': 'pending',
      'resolved': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Apply inside the app: the student's profile is the CV
  /// ([cvText] message + [cv] snapshot). Eligibility and expiry are
  /// checked by the caller for a friendly reason and again in
  /// firestore.rules, so a tampered client still cannot apply.
  Future<String> apply({
    required Opportunity opportunity,
    required String applicantId,
    required String applicantName,
    required String cvText,
    required Map<String, dynamic> cv,
  }) async {
    final ref = await _applications.add({
      'targetType': 'opportunity',
      'targetId': opportunity.id,
      'targetTitle': opportunity.title,
      'applicantId': applicantId,
      'applicantName': applicantName,
      'ownerId': opportunity.ownerId,
      'message': cvText,
      'status': 'Pending',
      'paymentStatus': 'not_applicable',
      'amount': 0,
      'packageName': '',
      'packagePrice': 0,
      if (cv.isNotEmpty) 'cv': cv,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    // Denormalized counter (+1 step only, rules-enforced). A counter
    // failure must not lose the application itself.
    try {
      await _col.doc(opportunity.id).update({
        'applicationsCount': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
    try {
      await db
          .collection('users')
          .doc(opportunity.ownerId)
          .collection('notifications')
          .add({
            'title': '$applicantName applied to ${opportunity.title}',
            'read': false,
            'route': '/my_opportunities',
            'createdAt': FieldValue.serverTimestamp(),
          });
    } catch (_) {}
    return ref.id;
  }

  /// Applications I received (company view), filtered to one
  /// opportunity by the caller. Queried by ownerId so the read
  /// rules can prove ownership.
  Stream<List<Map<String, dynamic>>> watchReceivedApplications(
    String ownerId,
  ) => _applications
      .where('ownerId', isEqualTo: ownerId)
      .snapshots()
      .map((snap) => _applicationMaps(snap));

  /// Admin view of one opportunity's applicants.
  Stream<List<Map<String, dynamic>>> watchApplicationsForOpportunity(
    String opportunityId,
  ) => _applications
      .where('targetId', isEqualTo: opportunityId)
      .snapshots()
      .map((snap) => _applicationMaps(snap));

  List<Map<String, dynamic>> _applicationMaps(
    QuerySnapshot<Map<String, dynamic>> snap,
  ) {
    final list = [
      for (final doc in snap.docs)
        if (doc.data()['targetType'] == 'opportunity')
          {'_id': doc.id, ...doc.data()},
    ];
    list.sort((a, b) {
      DateTime at(Map<String, dynamic> d) =>
          (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0);
      return at(b).compareTo(at(a));
    });
    return list;
  }

  /// Owner decision on an applicant: Viewed / Shortlisted /
  /// Accepted / Completed / Rejected (gated again in
  /// firestore.rules; no escrow step exists for opportunities).
  /// The student is notified in-app on every tracker change.
  Future<void> updateApplicationStatus(
    String applicationId,
    String status, {
    String applicantId = '',
    String opportunityTitle = '',
  }) async {
    await _applications.doc(applicationId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (applicantId.isEmpty) return;
    try {
      await db
          .collection('users')
          .doc(applicantId)
          .collection('notifications')
          .add({
            'title': status == 'Viewed'
                ? 'Your application for "$opportunityTitle" was viewed by the company'
                : 'Your application for "$opportunityTitle" is now $status',
            'read': false,
            'route': '/opportunities',
            'createdAt': FieldValue.serverTimestamp(),
          });
    } catch (_) {}
  }
}
