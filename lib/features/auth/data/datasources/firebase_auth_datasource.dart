import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../../../../core/config/access_config.dart';
import '../../../../core/parity.dart';
import '../../../../data/roll_claims.dart';
import '../../../media/data/student_card_storage.dart';
import '../../domain/account_deletion.dart';

/// Datasource (data layer): the only place that talks to Firebase Auth
/// and the users/{uid} profile document for authentication.
class FirebaseAuthDatasource {
  FirebaseAuthDatasource({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _authOverride = auth,
      _dbOverride = firestore;
  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _dbOverride;
  // Lazy getters: constructing the datasource never touches Firebase,
  // so unit tests can build the object graph without a Firebase app.
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  String? get currentUid {
    try {
      return _auth.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  Stream<String?> authStateChanges() =>
      _auth.authStateChanges().map((user) => user?.uid);

  List<String> get providerIds {
    try {
      return _auth.currentUser?.providerData
              .map((p) => p.providerId)
              .toList() ??
          const [];
    } catch (_) {
      return const [];
    }
  }

  bool get hasPasswordProvider => providerIds.contains('password');

  Future<Map<String, dynamic>> signIn(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    var doc = await _db.collection('users').doc(cred.user!.uid).get();
    if (!doc.exists) {
      // Orphaned account: sign-up created the Auth user but a later
      // step failed before the profile document was written (this
      // happened live when the verification email's continue-URL
      // domain was not authorized yet — every retry then said
      // "email already registered"). Heal it here instead of
      // locking the person out forever. The role is inferred from
      // the email rule students already live under; they can fix
      // their profile details in Edit Profile.
      await _db.collection('users').doc(cred.user!.uid).set({
        'name': cred.user!.displayName ?? email.split('@').first,
        'role': AccessConfig.isUniversityEmail(email) ? 'student' : 'client',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _savePrivateEmail(cred.user!.uid, email);
      doc = await _db.collection('users').doc(cred.user!.uid).get();
    }
    final data = doc.data();
    await _enforceNotBanned(data);
    final role = await _effectiveRole(email, data?['role'] as String?);
    await _enforceStudentEmail(
      role,
      email,
      method: data?['verificationMethod'] as String?,
    );
    return {
      'uid': cred.user!.uid,
      ...?data,
      'email': email,
      'emailVerified': cred.user!.emailVerified,
      'role': role,
    };
  }

  /// Student accounts are university-only: a student profile whose
  /// email is not .edu.pk is signed straight back out with a clear
  /// message. Clients and admins are unaffected.
  Future<void> _enforceStudentEmail(
    String? role,
    String email, {
    String? method,
  }) async {
    if (role == 'student' &&
        method != 'student_card' &&
        !AccessConfig.isUniversityEmail(email)) {
      await _auth.signOut();
      throw FirebaseAuthException(
        code: 'student-email-required',
        message: AccessConfig.studentEmailError,
      );
    }
  }

  /// Banned accounts never enter the app: an admin sets
  /// users/{uid}.banned = true (with banReason), and every sign-in
  /// path signs the user straight back out with a clear message.
  /// firestore.rules independently blocks all writes from a banned
  /// account, so bypassing this screen gains nothing.
  Future<void> _enforceNotBanned(Map<String, dynamic>? profile) async {
    if (AccessConfig.isBannedProfile(profile)) {
      final reason = AccessConfig.banReasonOf(profile);
      await signOut();
      throw FirebaseAuthException(
        code: 'account-banned',
        message: reason.isEmpty
            ? AccessConfig.bannedError
            : '${AccessConfig.bannedError} Reason: $reason',
      );
    }
  }

  /// App-entry check for a restored session (splash): returns the
  /// ban reason ('' when none was given) and signs the user out when
  /// the current account is banned; returns null when not banned.
  /// A profile that cannot be loaded does not lock anyone out here —
  /// firestore.rules still blocks a banned account's writes.
  Future<String?> currentBanReason() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    try {
      final doc = await _db.collection('users').doc(user.uid).get();
      final data = doc.data();
      if (!AccessConfig.isBannedProfile(data)) return null;
      final reason = AccessConfig.banReasonOf(data);
      await signOut();
      return reason;
    } catch (_) {
      return null;
    }
  }

  /// Admin allowlist: emails listed in Firestore config/admins
  /// (field `emails`) get admin portal access from their own
  /// profile, whatever their stored role says. Managed by Ali in
  /// Firebase Console; no app update needed to add/remove admins.
  Future<String?> _effectiveRole(String email, String? storedRole) async {
    if (storedRole == 'admin') return 'admin';
    if (AccessConfig.isAdminEmail(email)) return 'admin';
    try {
      final config = await _db
          .collection(AccessConfig.adminConfigCollection)
          .doc(AccessConfig.adminConfigDocument)
          .get();
      final emails =
          (config.data()?[AccessConfig.adminEmailsField] as List?)
              ?.map((e) => '$e')
              .toList() ??
          const <String>[];
      if (AccessConfig.isAdminEmail(email, emails)) return 'admin';
    } catch (_) {
      // Config doc missing/unreadable: fall back to the stored role.
    }
    return storedRole;
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    required String role,
    Map<String, dynamic> profile = const {},
  }) async {
    final method =
        profile['verificationMethod'] as String? ?? 'university_email';
    if (!AccessConfig.canRegisterAs(role, email, verificationMethod: method)) {
      throw FirebaseAuthException(
        code: 'student-email-required',
        message: AccessConfig.studentEmailError,
      );
    }
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = cred.user!;
    // Profile document first: once createUser succeeds the account
    // EXISTS, so nothing after it may fail the sign-up — otherwise
    // the person is told sign-up failed, retries, and is told the
    // email is already registered (exactly the live bug of
    // 21 Dec 2026, when the verification email threw
    // UNAUTHORIZED_DOMAIN for the not-yet-authorized continue URL).
    // Unique institute+roll for the student-card route: the
    // rollClaims document is created in the same batch as the
    // profile, so a second account with the same pair is refused
    // here — before any card upload — and the just-created Auth
    // user is removed again so the email stays usable.
    final institute = '${profile['university'] ?? ''}';
    final roll = '${profile['rollNumber'] ?? ''}';
    final claimId = method == StudentVerification.methodCard
        ? RollClaim.claimId(institute, roll)
        : null;
    bool? claimHeld;
    if (claimId != null) {
      try {
        claimHeld = await RollClaims.heldByMe(_db, claimId, user.uid);
      } on RollClaimTakenException {
        try {
          await user.delete();
        } catch (_) {}
        throw FirebaseAuthException(
          code: 'roll-already-registered',
          message: RollClaim.duplicateMessage,
        );
      }
    }
    final profileDoc = <String, dynamic>{
      'name': name,
      'role': role == 'client'
          ? 'client'
          : 'student', // admin is assigned only via Firebase Console
      // Onboarding fields (student card / client company). Never
      // trust verified/counters from the client payload.
      for (final e in profile.entries)
        if (!const {
          'verified',
          'banned',
          'premiumUntil',
          'followers',
          'following',
          'profileViews',
          'endorsements',
          'role',
          'email',
          'companyStatus',
          'showPhone',
          'phone',
          'studentCardUrl',
          'studentCardPath',
          'rollClaimId',
        }.contains(e.key))
          e.key: e.value,
      if (claimId != null) 'rollClaimId': claimId,
      if (claimId != null)
        'verificationRequestedAt': FieldValue.serverTimestamp(),
      // Company approval: new client pages wait for admin approval.
      'companyStatus': role == 'client' ? 'pending' : 'not_required',
      'showPhone': false,
      'createdAt': FieldValue.serverTimestamp(),
    };
    await _savePrivateEmail(user.uid, email);
    if (claimId == null || claimHeld == null) {
      await _db.collection('users').doc(user.uid).set(profileDoc);
    } else {
      final batch = _db.batch();
      batch.set(_db.collection('users').doc(user.uid), profileDoc);
      if (claimHeld == false) {
        batch.set(
          RollClaims.ref(_db, claimId),
          RollClaims.claimDoc(user.uid, institute, roll),
        );
      }
      try {
        await batch.commit();
      } on FirebaseException catch (e) {
        // Lost a race for the same pair: remove the Auth user and
        // report the duplicate plainly.
        var taken = false;
        if (e.code == 'permission-denied') {
          try {
            await RollClaims.heldByMe(_db, claimId, user.uid);
          } on RollClaimTakenException {
            taken = true;
          } catch (_) {}
        }
        if (!taken) rethrow;
        try {
          await user.delete();
        } catch (_) {}
        throw FirebaseAuthException(
          code: 'roll-already-registered',
          message: RollClaim.duplicateMessage,
        );
      }
    }
    try {
      await user.updateDisplayName(name);
    } catch (_) {
      // Display name also lives on the profile document; a failure
      // here must not orphan the account.
    }
    try {
      await _sendAuthEmail((settings) => user.sendEmailVerification(settings));
    } catch (_) {
      // Best effort: the verification screen can resend. Failing
      // sign-up here is what created orphaned accounts.
    }
  }

  Future<void> resendVerification() async {
    final user = _auth.currentUser;
    if (user == null) {
      // Never report success when nothing was sent.
      throw FirebaseAuthException(
        code: 'no-current-user',
        message:
            'Please sign in again so we can resend the verification email.',
      );
    }
    await user.reload();
    if (_auth.currentUser?.emailVerified ?? false) return;
    await _sendAuthEmail(
      (settings) => _auth.currentUser!.sendEmailVerification(settings),
    );
  }

  Future<bool> checkVerified() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  /// Continue URL for auth emails: after resetting/verifying, the
  /// user lands back on the Talaash website. The domain must be in
  /// Firebase Console -> Authentication -> Settings -> Authorized
  /// domains; talaash.microx.tech must be added there. If it is not
  /// authorized yet, _sendAuthEmail retries without the continue
  /// URL so the email still goes out.
  ///
  /// Note: the sender address of these emails is controlled by
  /// Firebase, not by this code. By default Firebase sends from
  /// noreply@talaash-79c42.firebaseapp.com. To send from a Talaash
  /// address (e.g. hello@talaash.microx.tech), set up a custom SMTP
  /// server in Firebase Console -> Authentication -> Templates ->
  /// SMTP settings, or customize the sender domain there.
  static final ActionCodeSettings _actionSettings = ActionCodeSettings(
    url: 'https://talaash.microx.tech/',
    handleCodeInApp: false,
  );

  /// True when Firebase rejected the continue URL / its domain.
  /// The live REST error is UNAUTHORIZED_DOMAIN ("Domain not
  /// allowlisted by project"), which surfaces under different
  /// codes across platforms (unauthorized-domain on web,
  /// unauthorized-continue-uri elsewhere) — match them all, not
  /// just the continue-uri spellings. Missing unauthorized-domain
  /// here is what broke sign-up on the GitHub Pages domain.
  static bool isContinueUriProblem(String code) =>
      code.contains('continue-uri') ||
      code.contains('unauthorized-domain') ||
      code.contains('dynamic-link-domain') ||
      code == 'invalid-continue-uri' ||
      code == 'missing-continue-uri';

  /// Sends an auth email with our continue URL. If Firebase rejects
  /// the URL (domain not authorized yet), retries without it so the
  /// email ALWAYS goes out — a missing continue URL must never
  /// break password reset or verification.
  Future<void> _sendAuthEmail(
    Future<void> Function(ActionCodeSettings?) send,
  ) async {
    await _auth.setLanguageCode('en');
    try {
      await send(_actionSettings);
    } on FirebaseAuthException catch (e) {
      if (isContinueUriProblem(e.code)) {
        await send(null);
      } else {
        rethrow;
      }
    }
  }

  Future<void> sendReset(String email) => _sendAuthEmail(
    (settings) => _auth.sendPasswordResetEmail(
      email: email,
      actionCodeSettings: settings,
    ),
  );

  /// Deletes the account (Play Store requirement): re-authenticates
  /// first — with the password for email accounts, or by re-running
  /// the social provider flow for Google/Apple/GitHub accounts (they
  /// have no password to type) — then removes the profile document
  /// and its private subcollections, then deletes the Auth user.
  Future<void> deleteAccount(String password) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Please sign in again and try once more.',
      );
    }
    if (hasPasswordProvider) {
      if (user.email == null || password.isEmpty) {
        throw FirebaseAuthException(
          code: 'password-required',
          message: 'Enter your password to confirm account deletion.',
        );
      }
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: user.email!, password: password),
      );
    } else {
      await _reauthenticateWithProvider(user);
    }
    final uid = user.uid;
    await _assertDeletionAllowed(user);
    await _deleteUserData(uid);
    await user.delete();
  }

  /// Permanent deletion is refused while money is in escrow or an
  /// order is active, and for admin accounts, so nobody can delete
  /// their way out of a live payment or leave the platform adminless.
  Future<void> _assertDeletionAllowed(User user) async {
    final uid = user.uid;
    var activeOrders = 0;
    var activeEscrow = 0;
    for (final field in ['buyerId', 'sellerId']) {
      try {
        final orders = await _db
            .collection('orders')
            .where(field, isEqualTo: uid)
            .get();
        for (final doc in orders.docs) {
          final data = doc.data();
          if (accountDeletionActiveOrderStatuses.contains(data['status'])) {
            activeOrders++;
          }
          if (accountDeletionActiveEscrowStatuses.contains(
            data['paymentStatus'],
          )) {
            activeEscrow++;
          }
        }
      } catch (_) {}
    }
    for (final field in ['applicantId', 'ownerId']) {
      try {
        final apps = await _db
            .collection('applications')
            .where(field, isEqualTo: uid)
            .get();
        for (final doc in apps.docs) {
          if (accountDeletionActiveEscrowStatuses.contains(
            doc.data()['paymentStatus'],
          )) {
            activeEscrow++;
          }
        }
      } catch (_) {}
    }
    var isAdmin = false;
    try {
      final profile = await _db.collection('users').doc(uid).get();
      final role = await _effectiveRole(
        user.email ?? '',
        profile.data()?['role'] as String?,
      );
      isAdmin = role == 'admin';
    } catch (_) {}
    final blockers = accountDeletionBlockers(
      activeOrders: activeOrders,
      activeEscrow: activeEscrow,
      isAdmin: isAdmin,
    );
    if (blockers.isNotEmpty) {
      throw FirebaseAuthException(
        code: 'deletion-blocked',
        message: blockers.first,
      );
    }
  }

  /// Removes everything account deletion promises to remove (see
  /// domain/account_deletion.dart, mirrored in PRIVACY_POLICY.md).
  /// Best-effort per collection: one failing cleanup must not trap
  /// the user in an account they asked to delete, but the profile
  /// document itself is deleted last and its failure propagates.
  /// Financial records with money in escrow are retained on purpose
  /// (reconciliation/dispute ledger) — that is policy, not a leak.
  Future<void> _deleteUserData(String uid) async {
    Future<void> deleteQuery(Query<Map<String, dynamic>> query) async {
      try {
        final snap = await query.get();
        for (final doc in snap.docs) {
          try {
            await doc.reference.delete();
          } catch (_) {}
        }
      } catch (_) {}
    }

    // Own subcollections, including the private payout doc.
    for (final sub in [
      'notifications',
      'portfolio',
      'saved',
      'relations',
      'gigs',
      'private',
    ]) {
      await deleteQuery(_db.collection('users').doc(uid).collection(sub));
    }
    // Public content.
    await deleteQuery(
      _db.collection('posts').where('authorId', isEqualTo: uid),
    );
    await deleteQuery(_db.collection('gigs').where('ownerId', isEqualTo: uid));
    await deleteQuery(
      _db.collection('projects').where('ownerId', isEqualTo: uid),
    );
    // Social graph, both directions.
    await deleteQuery(
      _db.collection('follows').where('followerId', isEqualTo: uid),
    );
    await deleteQuery(
      _db.collection('follows').where('targetId', isEqualTo: uid),
    );
    // Reviews and endorsements involving me, reports I filed.
    await deleteQuery(
      _db.collection('reviews').where('reviewerId', isEqualTo: uid),
    );
    await deleteQuery(
      _db.collection('reviews').where('revieweeId', isEqualTo: uid),
    );
    await deleteQuery(
      _db.collection('endorsements').where('studentId', isEqualTo: uid),
    );
    await deleteQuery(
      _db.collection('endorsements').where('endorserId', isEqualTo: uid),
    );
    await deleteQuery(
      _db.collection('reports').where('reporterId', isEqualTo: uid),
    );
    // Free the institute+roll claim so the pair can register again.
    await deleteQuery(
      _db.collection('rollClaims').where('uid', isEqualTo: uid),
    );
    // Unpaid Premium requests go; paid/active records are retained
    // as financial history (rules enforce the same line).
    try {
      final subs = await _db
          .collection('premiumSubscriptions')
          .where('userId', isEqualTo: uid)
          .get();
      for (final doc in subs.docs) {
        if (doc.data()['status'] != 'active') {
          try {
            await doc.reference.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
    // Pending applications with no money in escrow, both sides.
    // Funded/released/refunded applications are the escrow ledger
    // and are retained (see privacy policy).
    for (final field in ['applicantId', 'ownerId']) {
      try {
        final apps = await _db
            .collection('applications')
            .where(field, isEqualTo: uid)
            .get();
        for (final doc in apps.docs) {
          if ((doc.data()['paymentStatus'] ?? 'pending') == 'pending') {
            try {
              await doc.reference.delete();
            } catch (_) {}
          }
        }
      } catch (_) {}
    }
    // My likes on other people's posts.
    try {
      final liked = await _db
          .collection('posts')
          .where('likedBy', arrayContains: uid)
          .get();
      for (final doc in liked.docs) {
        try {
          await doc.reference.update({
            'likes': FieldValue.increment(-1),
            'likedBy': FieldValue.arrayRemove([uid]),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } catch (_) {}
      }
    } catch (_) {}
    // Soft-delete the text of messages I sent; the other participant
    // keeps the thread with "Message deleted" placeholders.
    try {
      final chats = await _db
          .collection('chats')
          .where('participantIds', arrayContains: uid)
          .get();
      for (final chat in chats.docs) {
        try {
          final mine = await chat.reference
              .collection('messages')
              .where('senderId', isEqualTo: uid)
              .get();
          for (final msg in mine.docs) {
            if (msg.data()['deleted'] != true) {
              try {
                await msg.reference.update({
                  'text': 'Message deleted',
                  'deleted': true,
                  'deletedAt': FieldValue.serverTimestamp(),
                });
              } catch (_) {}
            }
          }
        } catch (_) {}
      }
    } catch (_) {}
    // Connections, username claim, referrals and referral code.
    await deleteQuery(
      _db.collection('connections').where('participants', arrayContains: uid),
    );
    await deleteQuery(_db.collection('usernames').where('uid', isEqualTo: uid));
    await deleteQuery(
      _db.collection('referrals').where('referrerId', isEqualTo: uid),
    );
    try {
      await _db.collection('referrals').doc(uid).delete();
    } catch (_) {}
    await deleteQuery(
      _db.collection('referralCodes').where('uid', isEqualTo: uid),
    );
    // Own opportunities and applications to them / by me.
    try {
      final opps = await _db
          .collection('opportunities')
          .where('ownerId', isEqualTo: uid)
          .get();
      for (final opp in opps.docs) {
        await deleteQuery(
          _db.collection('applications').where('targetId', isEqualTo: opp.id),
        );
        try {
          await opp.reference.delete();
        } catch (_) {}
      }
    } catch (_) {}
    // Own buyer briefs (with their offers) and my offers elsewhere.
    try {
      final briefs = await _db
          .collection('briefs')
          .where('buyerId', isEqualTo: uid)
          .get();
      for (final brief in briefs.docs) {
        await deleteQuery(brief.reference.collection('offers'));
        try {
          await brief.reference.delete();
        } catch (_) {}
      }
      final allBriefs = await _db.collection('briefs').get();
      for (final brief in allBriefs.docs) {
        try {
          await brief.reference.collection('offers').doc(uid).delete();
        } catch (_) {}
      }
    } catch (_) {}
    // Anonymize final orders in place (ledger kept, PII scrubbed) and
    // queue my uploaded media for permanent destruction.
    final mediaUrls = <String>{};
    for (final field in ['buyerId', 'sellerId']) {
      try {
        final orders = await _db
            .collection('orders')
            .where(field, isEqualTo: uid)
            .get();
        for (final doc in orders.docs) {
          final data = doc.data();
          for (final key in ['screenshotUrl', 'deliveryAttachmentUrl']) {
            final url = data[key];
            if (url is String &&
                url.startsWith('https://res.cloudinary.com/')) {
              mediaUrls.add(url);
            }
          }
          try {
            await doc.reference.update({
              'buyerName': 'Deleted user',
              'sellerName': 'Deleted user',
              'payerNumber': 'deleted',
              'screenshotUrl': '',
              'requirementAnswers': <String, dynamic>{},
              'deliveryMessage': '',
              'deliveryAttachmentUrl': '',
              'revisionNote': '',
              'disputeReason': '',
              'resolutionNote': '',
              'updatedAt': FieldValue.serverTimestamp(),
            });
          } catch (_) {}
        }
      } catch (_) {}
    }
    try {
      final profile = await _db.collection('users').doc(uid).get();
      for (final key in ['avatarUrl', 'photoUrl', 'coverUrl', 'bannerUrl']) {
        final url = profile.data()?[key];
        if (url is String && url.startsWith('https://res.cloudinary.com/')) {
          mediaUrls.add(url);
        }
      }
    } catch (_) {}
    for (final url in mediaUrls) {
      try {
        await _db.collection('mediaDeletionQueue').add({
          'url': url,
          'ownerId': uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {}
    }
    // One PII-free audit line: counts only, no name/email/phone.
    try {
      await _db.collection('admin_logs').add({
        'adminId': uid,
        'action': 'account_deleted',
        'targetType': 'user',
        'details': 'mediaQueued=${mediaUrls.length}',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
    // Private student card object (student-cards/{uid}/...) goes
    // with the account; best-effort so a Storage hiccup cannot
    // trap the user in an account they asked to delete.
    await StudentCardStorage().deleteAllFor(uid);
    // Profile last: if this fails the account still exists and the
    // user can retry, instead of a headless Auth user.
    await _db.collection('users').doc(uid).delete();
  }

  /// Re-auth for social accounts: fresh provider credential, checked
  /// against the same uid so a different account can never confirm
  /// deletion of this one.
  Future<void> _reauthenticateWithProvider(User user) async {
    final providers = providerIds;
    try {
      if (providers.contains('google.com')) {
        if (kIsWeb) {
          await user.reauthenticateWithPopup(GoogleAuthProvider());
        } else {
          if (!_googleReady) {
            await GoogleSignIn.instance.initialize(
              serverClientId: googleServerClientId,
            );
            _googleReady = true;
          }
          final account = await GoogleSignIn.instance.authenticate(
            scopeHint: const ['email', 'profile'],
          );
          final idToken = account.authentication.idToken;
          if (idToken == null) {
            throw FirebaseAuthException(
              code: 'reauth-failed',
              message:
                  'Could not confirm your Google account. Please sign out, sign in again, then delete the account.',
            );
          }
          await user.reauthenticateWithCredential(
            GoogleAuthProvider.credential(idToken: idToken),
          );
        }
      } else if (providers.contains('apple.com')) {
        await user.reauthenticateWithProvider(OAuthProvider('apple.com'));
      } else if (providers.contains('github.com')) {
        if (kIsWeb) {
          await user.reauthenticateWithPopup(GithubAuthProvider());
        } else {
          await user.reauthenticateWithProvider(GithubAuthProvider());
        }
      } else {
        throw FirebaseAuthException(
          code: 'reauth-unsupported',
          message:
              'Please sign out, sign in again, then delete the account so we can confirm it is really you.',
        );
      }
    } on FirebaseAuthException {
      rethrow;
    } catch (_) {
      throw FirebaseAuthException(
        code: 'reauth-failed',
        message:
            'Could not confirm your account. Please sign out, sign in again, then delete the account.',
      );
    }
    if (_auth.currentUser?.uid != user.uid) {
      throw FirebaseAuthException(
        code: 'reauth-mismatch',
        message:
            'That was a different account. Sign in with the account you want to delete and try again.',
      );
    }
  }

  // ---- Google / Apple sign-in -------------------------------------
  // Web uses Firebase popup providers. Android Google uses the native
  // google_sign_in flow; iOS/macOS Apple uses the native sheet. If a
  // provider is not enabled in the Firebase console yet, Firebase
  // throws 'operation-not-allowed' and the UI shows a graceful message
  // instead of crashing.

  /// Web OAuth client ID (google-services.json oauth_client type 3),
  /// created when the Google provider is enabled in Firebase Console.
  /// Android needs it as serverClientId to receive an ID token.
  static const String? googleServerClientId = null;

  bool _googleReady = false;

  Future<Map<String, dynamic>> signInWithGoogle() async {
    final UserCredential cred;
    if (kIsWeb) {
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..addScope('profile')
        ..setCustomParameters({'prompt': 'select_account'});
      cred = await _auth.signInWithPopup(provider);
    } else {
      if (!_googleReady) {
        await GoogleSignIn.instance.initialize(
          serverClientId: googleServerClientId,
        );
        _googleReady = true;
      }
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const ['email', 'profile'],
      );
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw FirebaseAuthException(
          code: 'google-no-id-token',
          message:
              'Google sign-in is not fully configured yet. Please use email sign-in for now.',
        );
      }
      cred = await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
    }
    return _socialResult(cred.user!, 'google');
  }

  Future<Map<String, dynamic>> signInWithApple() async {
    final UserCredential cred;
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      final rawNonce = _randomNonce();
      final apple = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: sha256.convert(utf8.encode(rawNonce)).toString(),
      );
      final oauth = OAuthProvider(
        'apple.com',
      ).credential(idToken: apple.identityToken, rawNonce: rawNonce);
      cred = await _auth.signInWithCredential(oauth);
      // Apple only shares the name on the very first sign-in.
      final fullName = [
        apple.givenName,
        apple.familyName,
      ].where((part) => part != null && part.isNotEmpty).join(' ');
      if (fullName.isNotEmpty &&
          (cred.user!.displayName == null || cred.user!.displayName!.isEmpty)) {
        await cred.user!.updateDisplayName(fullName);
      }
    } else if (kIsWeb) {
      final provider = OAuthProvider('apple.com')
        ..addScope('email')
        ..addScope('name');
      cred = await _auth.signInWithPopup(provider);
    } else {
      final provider = OAuthProvider('apple.com')
        ..addScope('email')
        ..addScope('name');
      cred = await _auth.signInWithProvider(provider);
    }
    return _socialResult(cred.user!, 'apple');
  }

  /// GitHub sign-in via Firebase OAuth provider. Needs the GitHub
  /// provider enabled in Firebase Console (Authentication ->
  /// Sign-in method -> GitHub) with a GitHub OAuth app's client ID
  /// and secret; until then Firebase throws 'operation-not-allowed'
  /// and the UI shows a graceful message. The student .edu.pk rule
  /// is enforced exactly like Google/Apple.
  Future<Map<String, dynamic>> signInWithGitHub() async {
    final provider = GithubAuthProvider()
      ..addScope('user:email')
      ..addScope('read:user');
    final UserCredential cred;
    if (kIsWeb) {
      cred = await _auth.signInWithPopup(provider);
    } else {
      cred = await _auth.signInWithProvider(provider);
    }
    return _socialResult(cred.user!, 'github');
  }

  /// Existing profile -> straight in. No profile yet -> the UI asks the
  /// user to choose Student or Client, then [completeSocialSignUp]
  /// creates the document (same shape as email sign-up).
  Future<Map<String, dynamic>> _socialResult(User user, String provider) async {
    final doc = await _db.collection('users').doc(user.uid).get();
    final data = doc.data();
    // The AUTH email decides admin/student access — never the email
    // stored on the profile document, which the user can edit.
    final email = user.email ?? (data?['email'] as String?) ?? '';
    if (data != null) await _enforceNotBanned(data);
    final role = await _effectiveRole(email, data?['role'] as String?);
    if (data != null)
      await _enforceStudentEmail(
        role,
        email,
        method: data['verificationMethod'] as String?,
      );
    return {
      'uid': user.uid,
      'name': (data?['name'] as String?) ?? user.displayName ?? '',
      'email': email,
      'provider': provider,
      'emailVerified': user.emailVerified,
      if (data != null) 'role': role,
      'needsRole': data == null,
    };
  }

  Future<Map<String, dynamic>> completeSocialSignUp(String role) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Please sign in again and try once more.',
      );
    }
    final ref = _db.collection('users').doc(user.uid);
    final existing = await ref.get();
    if (existing.exists) await _enforceNotBanned(existing.data());
    final safeRole = role == 'client' ? 'client' : 'student';
    if (!AccessConfig.canRegisterAs(safeRole, user.email ?? '')) {
      await _auth.signOut();
      throw FirebaseAuthException(
        code: 'student-email-required',
        message: AccessConfig.studentEmailError,
      );
    }
    if (!existing.exists) {
      await ref.set({
        'name': user.displayName ?? (user.email ?? '').split('@').first,
        'role': safeRole, // admin is assigned only via Firebase Console
        'companyStatus': safeRole == 'client' ? 'pending' : 'not_required',
        'showPhone': false,
        if (user.photoURL != null) 'photoUrl': user.photoURL,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _savePrivateEmail(user.uid, user.email ?? '');
    }
    final doc = await ref.get();
    final effective = await _effectiveRole(
      user.email ?? '',
      doc.data()?['role'] as String?,
    );
    return {
      'uid': user.uid,
      ...?doc.data(),
      'email': user.email ?? '',
      'emailVerified': user.emailVerified,
      'role': effective,
    };
  }

  /// Email lives in users/{uid}/private/contact, never on the
  /// signed-in-readable profile document.
  Future<void> _savePrivateEmail(String uid, String email) async {
    if (email.isEmpty) return;
    try {
      await _db
          .collection('users')
          .doc(uid)
          .collection('private')
          .doc('contact')
          .set({
            'email': email,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (_) {}
  }

  String _randomNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }

  Future<void> signOut() async {
    if (!kIsWeb) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Google session may not exist (email/Apple user) — ignore.
      }
    }
    await _auth.signOut();
  }
}
