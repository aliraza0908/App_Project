import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

import '../../domain/interview.dart';
import '../models/interview_model.dart';

class InterviewFirestoreDatasource {
  InterviewFirestoreDatasource({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _db = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  static const _functionsRegion = 'us-central1';
  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('interviews');

  Future<String> create(Interview interview) async =>
      (await _call('create', {
        'studentId': interview.studentId,
        'scheduledAt': interview.scheduledAt.toUtc().toIso8601String(),
      }))['id'] as String;

  Stream<List<Interview>> watchForCompany(String companyId) =>
      _watch('companyId', companyId);

  Stream<List<Interview>> watchForStudent(String studentId) =>
      _watch('studentId', studentId);

  Future<void> respondToInvite({
    required String interviewId,
    required String status,
  }) async {
    await _call('respond', {
      'interviewId': interviewId,
      'status': status,
    });
  }

  Future<void> requestNewTime({
    required String interviewId,
    required DateTime requestedAt,
  }) async {
    await _call('request_time', {
      'interviewId': interviewId,
      'requestedAt': requestedAt.toUtc().toIso8601String(),
    });
  }

  Future<void> respondToTimeRequest({
    required String interviewId,
    required bool approve,
  }) async {
    await _call('respond_time', {
      'interviewId': interviewId,
      'approve': approve,
    });
  }

  Future<void> cancelInterview(String interviewId) async {
    await _call('cancel', {'interviewId': interviewId});
  }

  Future<bool> getReminderEnabled(String uid) async {
    final snapshot = await _db.collection('users').doc(uid).get();
    return snapshot.data()?['interviewRemindersEnabled'] as bool? ?? true;
  }

  Future<void> setReminderEnabled(String uid, bool enabled) =>
      _db.collection('users').doc(uid).set(
        {'interviewRemindersEnabled': enabled},
        SetOptions(merge: true),
      );

  Future<Map<String, dynamic>> _call(
    String action,
    Map<String, Object?> payload,
  ) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in before managing interviews.');
    final token = await user.getIdToken();
    if (token == null) throw StateError('Could not verify your account.');
    final projectId = Firebase.app().options.projectId;
    final response = await http.post(
      Uri.https(
        '$_functionsRegion-$projectId.cloudfunctions.net',
        '/manageInterview',
      ),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'action': action, ...payload}),
    );
    final result = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 409) {
      throw InterviewConflictException(
        result['error'] as String? ?? 'This time conflicts with another interview.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        result['error'] as String? ?? 'Could not update the interview.',
      );
    }
    return result;
  }

  Stream<List<Interview>> _watch(String participantField, String uid) =>
      _collection
          .where(participantField, isEqualTo: uid)
          .snapshots()
          .map((snapshot) {
            final interviews = snapshot.docs
                .map((doc) => InterviewModel.fromMap(doc.id, doc.data()))
                .toList();
            interviews.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
            return interviews;
          });
}
