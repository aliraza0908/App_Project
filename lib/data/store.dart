import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/utils.dart';
import '../features/applications/data/datasources/application_firestore_datasource.dart';
import '../features/applications/data/repositories/application_repository_impl.dart';
import '../features/applications/domain/entities/application.dart';
import '../features/applications/domain/repositories/application_repository.dart';
import '../features/applications/domain/usecases/application_usecases.dart';
import '../features/auth/data/datasources/firebase_auth_datasource.dart';
import '../features/auth/data/repositories/auth_repository_impl.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/gigs/data/datasources/gig_firestore_datasource.dart';
import '../features/gigs/data/repositories/gig_repository_impl.dart';
import '../features/gigs/domain/repositories/gig_repository.dart';
import '../features/messages/data/datasources/message_firestore_datasource.dart';
import '../features/messages/data/repositories/message_repository_impl.dart';
import '../features/messages/domain/repositories/message_repository.dart';
import '../features/messages/domain/usecases/message_usecases.dart';
import '../features/media/data/cloudinary_media_repository.dart';
import '../features/notifications/data/push_notification_service.dart';
import '../features/media/domain/media_repository.dart';
import '../features/payments/data/payment_gateways.dart';
import '../features/payments/domain/manual_payment.dart';
import '../features/payments/domain/payment_gateway.dart';
import '../features/reviews/data/review_repository.dart';
import '../features/reviews/domain/review.dart';
import 'notification_repository.dart';
import 'portfolio_repository.dart';
import 'post_repository.dart';
import 'project_repository.dart';
import 'report_repository.dart';
import 'saved_repository.dart';
import 'user_repository.dart';
import '../shared/models/app_entities.dart';

export 'app_scope.dart';
export '../shared/models/app_entities.dart';

/// App-level state holder (shared ViewModel for secondary features).
///
/// Data flow: View -> TalaashStore -> Repository -> Firestore, and back
/// through stream subscriptions started on sign-in ([_hydrate]).
/// Mutations update local state optimistically and write through the
/// repositories; Firestore streams then confirm the real state.
/// Only UI preferences are kept in SharedPreferences — never content.
class TalaashStore extends ChangeNotifier {
  TalaashStore({
    AuthRepository? authRepository,
    GigRepository? gigRepository,
    ApplicationRepository? applicationRepository,
    MessageRepository? messageRepository,
  })  : authRepository = authRepository ?? AuthRepositoryImpl(FirebaseAuthDatasource()),
        gigRepository = gigRepository ?? GigRepositoryImpl(GigFirestoreDatasource()),
        applicationRepository = applicationRepository ?? ApplicationRepositoryImpl(ApplicationFirestoreDatasource()),
        messageRepository = messageRepository ?? MessageRepositoryImpl(MessageFirestoreDatasource());

  final AuthRepository authRepository;
  final GigRepository gigRepository;
  final ApplicationRepository applicationRepository;
  final MessageRepository messageRepository;
  final _posts = PostRepository();
  final _projects = ProjectRepository();
  final _notifications = NotificationRepository();
  final _portfolioRepo = PortfolioRepository();
  final _saved = SavedRepository();
  final _users = UserRepository();
  final _reports = ReportRepository();
  final MediaRepository mediaRepository = CloudinaryMediaRepository();
  final _reviewsRepo = ReviewRepository();
  final PaymentGateway paymentGateway = defaultPaymentGateway();
  final List<Review> reviews = [];
  double myRatingAverage = 0;
  int myRatingCount = 0;

  bool hasReviewed(String applicationId) =>
      reviews.any((r) => r.applicationId == applicationId && r.reviewerId == _uid);

  void _applyRatings() {
    final uid = _uid;
    if (uid != null) {
      final mine = ratingSummary(reviews, uid);
      myRatingAverage = mine.average;
      myRatingCount = mine.count;
    }
    for (final m in members) {
      if (m.uid == null) continue;
      final summary = ratingSummary(reviews, m.uid!);
      m.ratingAverage = summary.average;
      m.ratingCount = summary.count;
    }
  }

  Future<void> submitReview(TApplication a, int rating, String text) async {
    final uid = _uid;
    if (uid == null || a.docId == null) return;
    final reviewee = a.applicantId == uid ? a.ownerId : a.applicantId;
    if (reviewee == null || reviewee.isEmpty) return;
    await _reviewsRepo.submit(Review(
      id: '${a.docId}_$uid',
      applicationId: a.docId!,
      reviewerId: uid,
      revieweeId: reviewee,
      rating: rating,
      text: text,
      reviewerName: name,
    ));
    _notify(reviewee, '$name left you a $rating-star review');
  }

  /// Applications whose manual payment awaits admin verification.
  /// Populated only for admin accounts (see [_watchAdminPayments]).
  final List<TApplication> pendingVerificationPayments = [];
  bool _adminPaymentsWatching = false;

  /// Payer submits a manual JazzCash/Easypaisa payment: uploads the
  /// optional screenshot, writes the TID/proof fields and moves the
  /// escrow to pending_verification for admin verification.
  Future<void> submitManualPayment(
    TApplication a, {
    required String paymentMethod,
    required String tid,
    Uint8List? screenshotBytes,
    String? screenshotName,
    void Function(double progress)? onProgress,
  }) async {
    final uid = _uid;
    if (uid == null) throw const PaymentException('Please sign in again.');
    if (a.docId == null) {
      throw const PaymentException('This application is not saved yet. Please try again in a moment.');
    }
    if (!manualPaymentMethods.containsKey(paymentMethod)) {
      throw const PaymentException('Please choose JazzCash or Easypaisa.');
    }
    if (!isValidTid(tid)) {
      throw const PaymentException(
          'Please enter a valid Transaction ID (TID) from your JazzCash/Easypaisa receipt.');
    }
    if (!canTransitionPayment(a.paymentStatus, 'pending_verification')) {
      throw PaymentException(
          'Payment cannot be submitted while it is ${paymentStatusLabel(a.paymentStatus).toLowerCase()}.');
    }
    var screenshotUrl = '';
    if (screenshotBytes != null) {
      screenshotUrl = await mediaRepository.uploadPaymentScreenshot(
        applicationId: a.docId!,
        uid: uid,
        bytes: screenshotBytes,
        filename: screenshotName ?? 'payment_screenshot.jpg',
        onProgress: onProgress,
      );
    }
    await applicationRepository.submitManualPayment(
      a.docId!,
      paymentMethod: paymentMethod,
      paymentNumber: manualPaymentNumber,
      tid: tid.trim(),
      screenshotUrl: screenshotUrl,
      submittedBy: uid,
    );
    a.paymentStatus = 'pending_verification';
    a.paymentMethod = paymentMethod;
    a.paymentNumber = manualPaymentNumber;
    a.tid = tid.trim();
    a.screenshotUrl = screenshotUrl;
    a.submittedBy = uid;
    a.submittedAt = DateTime.now();
    a.rejectionNote = '';
    if (a.applicantId != null && a.applicantId != uid) {
      _notify(a.applicantId!,
          'Payment for ${a.targetTitle} was submitted and is pending verification',
          route: '/my_applications');
    }
    refresh();
  }

  /// Admin verifies a manual payment: pending_verification -> funded.
  Future<void> verifyManualPayment(TApplication a) async {
    final uid = _uid;
    if (uid == null || a.docId == null) return;
    if (!canTransitionPayment(a.paymentStatus, 'funded')) {
      throw PaymentException(
          'Only a payment pending verification can be verified.');
    }
    await applicationRepository.verifyManualPayment(a.docId!, verifiedBy: uid);
    a.paymentStatus = 'funded';
    a.verifiedBy = uid;
    a.verifiedAt = DateTime.now();
    a.rejectionNote = '';
    pendingVerificationPayments.removeWhere((p) => p.docId == a.docId);
    for (final other in [a.ownerId, a.applicantId]) {
      if (other != null && other != uid) {
        _notify(other, 'Payment for ${a.targetTitle} is verified and funded in escrow',
            route: '/payments_overview');
      }
    }
    refresh();
  }

  /// Admin rejects a manual payment: back to pending, with a note the
  /// payer sees so they can pay again and resubmit.
  Future<void> rejectManualPayment(TApplication a, String note) async {
    final uid = _uid;
    if (uid == null || a.docId == null) return;
    if (!canTransitionPayment(a.paymentStatus, 'pending')) {
      throw PaymentException(
          'Only a payment pending verification can be rejected.');
    }
    final cleanNote = note.trim().isEmpty
        ? 'We could not verify this payment. Please check the amount and TID, then submit again.'
        : note.trim();
    await applicationRepository.rejectManualPayment(a.docId!,
        verifiedBy: uid, rejectionNote: cleanNote);
    a.paymentStatus = 'pending';
    a.verifiedBy = uid;
    a.verifiedAt = DateTime.now();
    a.rejectionNote = cleanNote;
    pendingVerificationPayments.removeWhere((p) => p.docId == a.docId);
    final payer = a.submittedBy ?? a.ownerId;
    if (payer != null && payer != uid) {
      _notify(payer, 'Payment for ${a.targetTitle} could not be verified. Please review and resubmit.',
          route: '/payments_overview');
    }
    refresh();
  }

  /// Escrow step via the payment gateway, then persist the new state.
  /// Manual payments can never be self-funded: 'funded' is reached
  /// only through admin verification (or the future Stripe gateway).
  Future<void> changePaymentStatus(TApplication a, String next) async {
    if (a.docId == null) return;
    if (!canTransitionPayment(a.paymentStatus, next)) {
      throw PaymentException('Cannot move payment from ${a.paymentStatus} to $next.');
    }
    if (next == 'funded' && paymentGateway is! StripePaymentGateway) {
      throw const PaymentException(
          'Please pay via JazzCash or Easypaisa and submit your Transaction ID (TID) for verification.');
    }
    switch (next) {
      case 'funded':
        await paymentGateway.fundEscrow(applicationId: a.docId!, amountPkr: a.amount);
      case 'released':
        await paymentGateway.releaseEscrow(applicationId: a.docId!, amountPkr: a.amount);
      case 'refunded':
        await paymentGateway.refundEscrow(applicationId: a.docId!, amountPkr: a.amount);
    }
    a.paymentStatus = next;
    await applicationRepository.updatePaymentStatus(a.docId!, next);
    if (a.applicantId != null && a.applicantId != _uid) {
      _notify(a.applicantId!, 'Payment for ${a.targetTitle} is now $next');
    }
    refresh();
  }

  /// Uploads an image for the signed-in user; returns download URL.
  Future<String> uploadImage(String folder, Uint8List bytes, String filename,
      {void Function(double)? onProgress}) {
    final uid = _uid;
    if (uid == null) throw const MediaException('Please sign in again.');
    return mediaRepository.uploadImage(
        uid: uid, folder: folder, bytes: bytes, filename: filename, onProgress: onProgress);
  }

  String role = 'student';
  String name = '';
  String email = '';
  String about = '';
  String skills = '';
  int semester = 1;
  bool signedIn = false;
  /// True while the first Firestore streams are still arriving.
  bool loading = false;
  /// 'system' | 'light' | 'dark' — persisted UI preference.
  String themeModeName = 'system';
  ThemeMode get themeMode => switch (themeModeName) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
  void setThemeMode(String name) { themeModeName = name; refresh(); }
  /// First-launch onboarding shown once.
  bool onboardingSeen = false;
  void markOnboardingSeen() { onboardingSeen = true; refresh(); }
  String photoUrl = '';
  /// 0-100 based on filled profile fields.
  int get profileCompleteness {
    var score = 0;
    if (name.trim().isNotEmpty) score += 20;
    if (photoUrl.isNotEmpty) score += 20;
    if (about.trim().length >= 20) score += 20;
    if (skills.trim().isNotEmpty) score += 20;
    if (portfolio.isNotEmpty) score += 20;
    return score;
  }
  bool notificationsEnabled = true;
  bool onlySavedFeed = false;
  bool discoverable = true;
  bool myVerified = false;
  String myVerificationStatus = 'none';
  bool premiumWaitlist = false;
  bool moderationEnabled = true;
  bool hiringEnabled = true;
  String search = '';
  String category = 'All';
  int? activePostId, activeGigId, activeProjectId, activeMemberId;
  bool applyProjectMode = false;
  int maxRate = 40000, minSemester = 1;
  final Map<int, String> gigApplications = {};
  final Set<int> savedProjects = {};
  final List<String> alerts = [];
  final List<String> portfolio = [];
  final Map<String, String> portfolioDetails = {};
  final Map<String, String> portfolioImages = {};
  final Map<String, String> _portfolioDocIds = {};
  final List<TPost> posts = [];
  final List<TGig> gigs = [];
  final List<TProject> projects = [];
  final List<TMember> members = [];
  final List<TApplication> applications = [];
  final List<TChat> chats = [];
  final List<TChatThread> chatThreads = [];
  final List<TReport> reports = [];
  String? activeChatId;
  String? activeChatOtherUid;
  String activeChatTitle = 'Conversation';
  String? _uid;
  String? get uid => _uid;
  int _next = 1;
  Timer? _saveTimer;
  StreamSubscription<String?>? _authSub;
  final List<StreamSubscription<dynamic>> _subs = [];
  StreamSubscription<dynamic>? _chatSub;
  // Lazy: constructing the store must not touch platform plugins
  // (keeps unit tests and first frame safe).
  SharedPreferencesAsync? _prefsInstance;
  SharedPreferencesAsync get _prefs => _prefsInstance ??= SharedPreferencesAsync();
  static const _storageKey = 'talaash_settings_v3';

  void refresh() {
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 180), () { unawaited(saveSnapshot()); });
  }

  /// Loads local UI preferences and starts listening to auth state.
  /// When a user is signed in, [_hydrate] subscribes to Firestore.
  Future<void> loadSnapshot() async {
    try {
      final raw = await _prefs.getString(_storageKey);
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        notificationsEnabled = data['notificationsEnabled'] as bool? ?? notificationsEnabled;
        onlySavedFeed = data['onlySavedFeed'] as bool? ?? onlySavedFeed;
        discoverable = data['discoverable'] as bool? ?? discoverable;
        moderationEnabled = data['moderationEnabled'] as bool? ?? moderationEnabled;
        hiringEnabled = data['hiringEnabled'] as bool? ?? hiringEnabled;
        role = data['role'] as String? ?? role;
        themeModeName = data['themeModeName'] as String? ?? themeModeName;
        onboardingSeen = data['onboardingSeen'] as bool? ?? onboardingSeen;
      }
    } catch (_) {
      // Preferences are optional; the app remains usable without them.
    }
    try {
      _authSub ??= authRepository.authStateChanges().listen(_onAuthChanged, onError: (_) {});
    } catch (_) {
      // Firebase not initialized (e.g. widget tests): stay signed out.
    }
    notifyListeners();
  }

  Map<String, dynamic> snapshot() => {
        'role': role,
        'themeModeName': themeModeName,
        'onboardingSeen': onboardingSeen,
        'notificationsEnabled': notificationsEnabled,
        'onlySavedFeed': onlySavedFeed,
        'discoverable': discoverable,
        'moderationEnabled': moderationEnabled,
        'hiringEnabled': hiringEnabled,
      };

  Future<void> saveSnapshot() async {
    try { await _prefs.setString(_storageKey, jsonEncode(snapshot())); } catch (_) {}
  }

  void _onAuthChanged(String? uid) {
    if (uid == null) {
      _uid = null;
      signedIn = false;
      _cancelSubs();
      _clearContent();
      notifyListeners();
      return;
    }
    if (_uid == uid && signedIn) return;
    _uid = uid;
    signedIn = true;
    loading = true;
    _hydrate(uid);
  }

  void _clearContent() {
    posts.clear(); gigs.clear(); projects.clear(); members.clear();
    applications.clear(); chats.clear(); chatThreads.clear(); reports.clear(); reviews.clear();
    pendingVerificationPayments.clear(); _adminPaymentsWatching = false;
    alerts.clear(); portfolio.clear(); portfolioDetails.clear(); portfolioImages.clear();
    _portfolioDocIds.clear(); gigApplications.clear(); savedProjects.clear();
    activeChatId = null;
  }

  void _cancelSubs() {
    for (final sub in _subs) { unawaited(sub.cancel()); }
    _subs.clear();
    unawaited(_chatSub?.cancel() ?? Future.value());
    _chatSub = null;
  }

  void _listen<T>(Stream<T> stream, void Function(T) onData) {
    _subs.add(stream.listen(onData, onError: (_) {}));
  }

  /// Subscribes to every real collection the views read. Each stream
  /// replaces its list wholesale, so the UI always shows Firestore truth.
  void _hydrate(String uid) {
    _cancelSubs();
    unawaited(PushNotificationService.instance.saveTokenForUser(uid));
    unawaited(_loadProfile(uid));
    _listen(_posts.watchPosts(), (docs) {
      final savedIds = posts.where((p) => p.saved).map((p) => p.docId).toSet();
      posts..clear()..addAll(docs.map((d) => TPost(
            stableIntId(d['_id'] as String),
            d['authorName'] as String? ?? 'Talaash user',
            d['text'] as String? ?? '',
            kind: d['kind'] as String? ?? 'Update',
            likes: (d['likes'] as num?)?.toInt() ?? 0,
            liked: (d['likedBy'] as List? ?? const []).contains(uid),
            saved: savedIds.contains(d['_id']),
            comments: (d['comments'] as List? ?? const []).map((c) {
              if (c is Map) return '${c['author'] ?? ''}: ${c['text'] ?? ''}';
              return c.toString();
            }).toList(),
            mediaName: d['mediaName'] as String?,
            mediaUrl: d['mediaUrl'] as String?,
            docId: d['_id'] as String,
            ownerId: d['authorId'] as String?,
          )));
      _applySaved();
      notifyListeners();
    });
    _listen(gigRepository.watchPublicGigs(), (list) {
      final savedIds = gigs.where((g) => g.saved).map((g) => g.docId).toSet();
      gigs..clear()..addAll(list.map((g) => TGig(
            stableIntId(g.id), g.title, g.category, g.price, g.description,
            g.ownerName.isEmpty ? 'Talaash user' : g.ownerName,
            saved: savedIds.contains(g.id), docId: g.id, ownerId: g.ownerId,
            imageUrl: g.imageUrl.isEmpty ? null : g.imageUrl,
          )));
      _applySaved();
      loading = false;
      notifyListeners();
    });
    _listen(_projects.watchProjects(), (docs) {
      projects..clear()..addAll(docs.map((d) => TProject(
            stableIntId(d['_id'] as String),
            d['title'] as String? ?? '',
            d['category'] as String? ?? 'Development',
            (d['budget'] as num?)?.toInt() ?? 0,
            d['description'] as String? ?? '',
            d['ownerName'] as String? ?? 'Talaash user',
            status: d['status'] as String? ?? 'Open',
            docId: d['_id'] as String,
            ownerId: d['ownerId'] as String?,
          )));
      _applySaved();
      notifyListeners();
    });
    _listen(_users.watchUsers(), (docs) {
      final flags = {for (final m in members) m.uid: m};
      members..clear()..addAll(docs.where((d) => d['_id'] != uid).map((d) {
        final old = flags[d['_id']];
        return TMember(
          stableIntId(d['_id'] as String),
          d['name'] as String? ?? 'Talaash user',
          (d['skills'] as String?)?.trim().isNotEmpty == true ? d['skills'] as String : (d['role'] as String? ?? 'student'),
          (d['semester'] as num?)?.toInt() ?? 1,
          (d['rate'] as num?)?.toInt() ?? 0,
          connected: old?.connected ?? false,
          shortlisted: old?.shortlisted ?? false,
          blocked: old?.blocked ?? false,
          uid: d['_id'] as String,
          photoUrl: d['photoUrl'] as String?,
          verified: d['verified'] == true,
          verificationStatus: d['verificationStatus'] as String? ?? 'none',
        );
      }));
      _applyRelations();
      _applyRatings();
      notifyListeners();
    });
    _listen(WatchMyApplications(applicationRepository)(uid), (list) => _mergeApplications(list, mine: true));
    _listen(WatchReceivedApplications(applicationRepository)(uid), (list) => _mergeApplications(list, mine: false));
    _listen(_notifications.watchNotifications(uid), (docs) {
      alerts..clear()..addAll(docs.map((d) => d['title'] as String? ?? ''));
      notifyListeners();
    });
    _listen(_portfolioRepo.watchPortfolio(uid), (docs) {
      portfolio.clear(); portfolioDetails.clear(); portfolioImages.clear(); _portfolioDocIds.clear();
      for (final d in docs) {
        final title = d['title'] as String? ?? '';
        if (title.isEmpty) continue;
        portfolio.add(title);
        portfolioDetails[title] = d['description'] as String? ?? '';
        portfolioImages[title] = d['imageUrl'] as String? ?? '';
        _portfolioDocIds[title] = d['_id'] as String;
      }
      notifyListeners();
    });
    _listen(_saved.watchSaved(uid), (docs) {
      _savedDocKeys..clear()..addAll(docs.map((d) => '${d['type']}_${d['targetId']}'));
      _applySaved();
      notifyListeners();
    });
    _listen(_saved.watchRelations(uid), (docs) {
      _relations..clear()..addEntries(docs.map((d) => MapEntry(d['_id'] as String, d)));
      _applyRelations();
      notifyListeners();
    });
    _listen(WatchThreads(messageRepository)(uid), (threads) {
      chatThreads..clear()..addAll(threads.map((t) => TChatThread(
            t.id, t.otherName(uid), t.lastMessage,
            otherUid: t.participantIds.where((p) => p != uid).fold<String?>(null, (prev, e) => prev ?? e),
          )));
      notifyListeners();
    });
    _listen(_reviewsRepo.watchReviews(), (list) {
      reviews..clear()..addAll(list);
      _applyRatings();
      notifyListeners();
    });
    _listen(_reports.watchReports(), (docs) {
      reports..clear()..addAll(docs.map((d) => TReport(
            stableIntId(d['_id'] as String),
            d['topic'] as String? ?? 'Report',
            resolved: d['resolved'] == true,
            docId: d['_id'] as String,
            reporterId: d['reporterId'] as String?,
          )));
      notifyListeners();
    });
  }

  final Set<String> _savedDocKeys = {};
  final Map<String, Map<String, dynamic>> _relations = {};

  void _applySaved() {
    for (final p in posts) { p.saved = _savedDocKeys.contains('post_${p.docId}'); }
    for (final g in gigs) { g.saved = _savedDocKeys.contains('gig_${g.docId}'); }
    savedProjects..clear()..addAll(projects
        .where((p) => _savedDocKeys.contains('project_${p.docId}'))
        .map((p) => p.id));
  }

  void _applyRelations() {
    for (final m in members) {
      final rel = _relations[m.uid];
      if (rel == null) continue;
      m.connected = rel['connected'] == true;
      m.shortlisted = rel['shortlisted'] == true;
      m.blocked = rel['blocked'] == true;
    }
  }

  TApplication _toTApplication(Application a) => TApplication(
        stableIntId(a.targetId),
        a.applicantId == _uid ? 0 : stableIntId(a.applicantId),
        a.message,
        status: a.status,
        docId: a.id,
        targetType: a.targetType,
        targetTitle: a.targetTitle,
        applicantId: a.applicantId,
        ownerId: a.ownerId,
        applicantName: a.applicantName,
        paymentStatus: a.paymentStatus,
        amount: a.amount,
        paymentMethod: a.paymentMethod,
        paymentNumber: a.paymentNumber,
        tid: a.tid,
        screenshotUrl: a.screenshotUrl,
        submittedBy: a.submittedBy,
        submittedAt: a.submittedAt,
        verifiedBy: a.verifiedBy,
        verifiedAt: a.verifiedAt,
        rejectionNote: a.rejectionNote,
      );

  final Map<String, TApplication> _myApps = {};
  final Map<String, TApplication> _receivedApps = {};
  void _mergeApplications(List<Application> list, {required bool mine}) {
    final target = mine ? _myApps : _receivedApps;
    target..clear()..addEntries(list.map((a) => MapEntry(a.id, _toTApplication(a))));
    applications..clear()..addAll({..._receivedApps, ..._myApps}.values);
    gigApplications..clear()..addEntries(_myApps.values
        .where((a) => a.targetType == 'gig')
        .map((a) => MapEntry(a.projectId, a.message)));
    notifyListeners();
  }

  Future<void> _loadProfile(String uid) async {
    try {
      final profile = await _users.fetchProfile(uid);
      if (profile == null || _uid != uid) return;
      name = profile['name'] as String? ?? name;
      email = profile['email'] as String? ?? email;
      role = profile['role'] as String? ?? role;
      about = profile['about'] as String? ?? about;
      skills = profile['skills'] as String? ?? skills;
      semester = (profile['semester'] as num?)?.toInt() ?? semester;
      discoverable = profile['discoverable'] as bool? ?? discoverable;
      photoUrl = profile['photoUrl'] as String? ?? photoUrl;
      myVerified = profile['verified'] == true;
      myVerificationStatus = profile['verificationStatus'] as String? ?? 'none';
      premiumWaitlist = profile['premiumWaitlist'] == true;
      if (role == 'admin') _watchAdminPayments();
      notifyListeners();
    } catch (_) {}
  }

  /// Admin-only stream of payments awaiting verification. Started
  /// after the profile confirms role == 'admin' (assigned manually in
  /// Firebase Console: users/{uid}.role = 'admin'); firestore.rules
  /// rejects this query for everyone else.
  void _watchAdminPayments() {
    if (_adminPaymentsWatching) return;
    _adminPaymentsWatching = true;
    _listen(applicationRepository.watchPendingVerification(), (list) {
      pendingVerificationPayments
        ..clear()
        ..addAll(list.map(_toTApplication));
      notifyListeners();
    });
  }

  /// Fire-and-forget remote write; Firestore queues it offline and the
  /// hydration streams reconcile local state with the server result.
  void _write(Future<void> future) {
    unawaited(future.catchError((_) {}));
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    unawaited(_authSub?.cancel() ?? Future.value());
    _cancelSubs();
    super.dispose();
  }

  int nextId() => _next++;
  void setRole(String next) { role = next; refresh(); }
  void login(String value, String nextRole) {
    email = value; role = nextRole; signedIn = true;
    final uid = authRepository.currentUid;
    if (uid != null && _uid != uid) { _uid = uid; _hydrate(uid); }
    refresh();
  }
  void editProfile(String nextName, String nextAbout, String nextSkills, int nextSemester, {String? nextPhotoUrl}) {
    name = nextName; about = nextAbout; skills = nextSkills; semester = nextSemester;
    if (nextPhotoUrl != null && nextPhotoUrl.isNotEmpty) photoUrl = nextPhotoUrl;
    final uid = _uid;
    if (uid != null) {
      _write(_users.updateProfile(uid, {
        'name': nextName, 'about': nextAbout, 'skills': nextSkills, 'semester': nextSemester,
        'photoUrl': photoUrl,
      }));
    }
    refresh();
  }
  TPost? post(int? id) { for (final p in posts) { if (p.id == id) return p; } return posts.isEmpty ? null : posts.first; }
  TGig? gig(int? id) { for (final g in gigs) { if (g.id == id) return g; } return gigs.isEmpty ? null : gigs.first; }
  TProject? project(int? id) { for (final p in projects) { if (p.id == id) return p; } return projects.isEmpty ? null : projects.first; }
  TMember? member(int? id) { for (final m in members) { if (m.id == id) return m; } return members.isEmpty ? null : members.first; }

  void createPost(String text, String kind, {Uint8List? mediaBytes, String? mediaName, String? mediaUrl}) {
    final local = TPost(nextId(), name, text, kind: kind, mediaBytes: mediaBytes, mediaName: mediaName, mediaUrl: mediaUrl, ownerId: _uid);
    posts.insert(0, local);
    final uid = _uid;
    if (uid != null) {
      _write(_posts.createPost(authorId: uid, authorName: name, text: text, kind: kind, mediaName: mediaName, mediaUrl: mediaUrl)
          .then((id) { local.docId = id; }));
      _notify(uid, 'Your $kind was published');
    }
    refresh();
  }
  void toggleLike(TPost p) {
    p.liked = !p.liked; p.likes += p.liked ? 1 : -1;
    if (p.docId != null && _uid != null) _write(_posts.setLiked(p.docId!, _uid!, p.liked));
    refresh();
  }
  void togglePostSave(TPost p) {
    p.saved = !p.saved;
    if (p.docId != null && _uid != null) _write(_saved.setSaved(_uid!, 'post', p.docId!, p.saved));
    refresh();
  }
  void deletePost(TPost p) {
    posts.remove(p);
    if (p.docId != null) _write(_posts.deletePost(p.docId!));
    refresh();
  }
  void comment(TPost p, String comment) {
    p.comments.add('$name: $comment');
    if (p.docId != null) _write(_posts.addComment(p.docId!, name, comment));
    refresh();
  }

  /// Store-level gig actions operate on the public listing. The full
  /// create/edit form (My Gigs) goes through GigsViewModel instead,
  /// which also writes users/{uid}/gigs.
  void createGig(String title, String category, int price, String description) {
    gigs.insert(0, TGig(nextId(), title, category, price, description, name, ownerId: _uid));
    refresh();
  }
  void editGig(TGig g, String title, String category, int price, String description) {
    g.title = title; g.category = category; g.price = price; g.description = description;
    refresh();
  }
  void deleteGig(TGig g) {
    gigs.remove(g);
    if (g.docId != null && g.ownerId == _uid) _write(gigRepository.deleteGig(g.docId!));
    refresh();
  }
  void toggleGigSave(TGig g) {
    g.saved = !g.saved;
    if (g.docId != null && _uid != null) _write(_saved.setSaved(_uid!, 'gig', g.docId!, g.saved));
    refresh();
  }

  void createProject(String title, String category, int budget, String description) {
    final local = TProject(nextId(), title, category, budget, description, name, ownerId: _uid);
    projects.insert(0, local);
    final uid = _uid;
    if (uid != null) {
      _write(_projects.createProject(ownerId: uid, ownerName: name, title: title, category: category, budget: budget, description: description)
          .then((id) { local.docId = id; }));
    }
    refresh();
  }
  void editProject(TProject p, String title, String category, int budget, String description) {
    p.title = title; p.category = category; p.budget = budget; p.description = description;
    if (p.docId != null) {
      _write(_projects.updateProject(p.docId!, title: title, category: category, budget: budget, description: description));
    }
    refresh();
  }
  void setProjectStatus(TProject p, String status) {
    p.status = status;
    if (p.docId != null) _write(_projects.setStatus(p.docId!, status));
    refresh();
  }
  void deleteProject(TProject p) {
    projects.remove(p);
    if (p.docId != null) _write(_projects.deleteProject(p.docId!));
    refresh();
  }

  void apply(TProject p, String message) {
    if (applications.any((a) => a.projectId == p.id && a.memberId == 0)) return;
    final local = TApplication(p.id, 0, message, targetType: 'project', targetTitle: p.title, applicantId: _uid, ownerId: p.ownerId, applicantName: name, amount: p.budget);
    applications.add(local);
    final uid = _uid;
    if (uid != null && p.docId != null) {
      _write(ApplyToTarget(applicationRepository)(Application(
        targetType: 'project', targetId: p.docId!, targetTitle: p.title,
        applicantId: uid, applicantName: name, ownerId: p.ownerId ?? '',
        message: message,
        amount: p.budget,
      )).then((id) { local.docId = id; }));
      _notify(uid, 'Application submitted for ${p.title}');
      if (p.ownerId != null && p.ownerId != uid) {
        _notify(p.ownerId!, '$name applied to ${p.title}', route: '/applications_received');
      }
    }
    refresh();
  }
  void applyToGig(TGig gig, String proposal) {
    gigApplications[gig.id] = proposal;
    final uid = _uid;
    if (uid != null && gig.docId != null) {
      _write(ApplyToTarget(applicationRepository)(Application(
        targetType: 'gig', targetId: gig.docId!, targetTitle: gig.title,
        applicantId: uid, applicantName: name, ownerId: gig.ownerId ?? '',
        message: proposal,
        amount: gig.price,
      )));
      _notify(uid, 'Applied to gig: ${gig.title}');
      if (gig.ownerId != null && gig.ownerId != uid) {
        _notify(gig.ownerId!, '$name applied to your gig ${gig.title}', route: '/applications_received');
      }
    }
    refresh();
  }
  void updateApplication(TApplication a, String status) {
    a.status = status;
    if (a.docId != null) {
      _write(UpdateApplicationStatus(applicationRepository)(a.docId!, status));
      if (a.applicantId != null && a.applicantId != _uid) {
        _notify(a.applicantId!, 'Your application for ${a.targetTitle} is $status', route: '/my_applications');
      }
    }
    refresh();
  }

  /// Verification tick flow: user requests (submits ID details note),
  /// admin approves in User management, tick appears everywhere.
  /// Rules stop users setting their own verified flag.
  Future<void> requestVerification(String idNote) async {
    if (_uid == null) return;
    myVerificationStatus = 'pending';
    notifyListeners();
    await _users.updateProfile(_uid!, {
      'verificationStatus': 'pending',
      'verificationNote': idNote.trim(),
    });
  }

  Future<void> adminSetVerified(TMember m, bool verified) async {
    if (m.uid == null) return;
    m.verified = verified;
    m.verificationStatus = verified ? 'verified' : 'rejected';
    notifyListeners();
    await _users.updateProfile(m.uid!, {
      'verified': verified,
      'verificationStatus': m.verificationStatus,
    });
  }

  Future<void> joinPremiumWaitlist() async {
    if (_uid == null) return;
    premiumWaitlist = true;
    notifyListeners();
    await _users.updateProfile(_uid!, {'premiumWaitlist': true});
  }

  void toggleConnection(TMember m) {
    m.connected = !m.connected;
    if (m.uid != null && _uid != null) _write(_saved.setRelation(_uid!, m.uid!, 'connected', m.connected));
    refresh();
  }
  void toggleShortlist(TMember m) {
    m.shortlisted = !m.shortlisted;
    if (m.uid != null && _uid != null) _write(_saved.setRelation(_uid!, m.uid!, 'shortlisted', m.shortlisted));
    refresh();
  }
  void toggleBlocked(TMember m) {
    m.blocked = !m.blocked;
    if (m.uid != null && _uid != null) _write(_saved.setRelation(_uid!, m.uid!, 'blocked', m.blocked));
    refresh();
  }
  void toggleProjectSave(TProject p) {
    final saved = !savedProjects.contains(p.id);
    saved ? savedProjects.add(p.id) : savedProjects.remove(p.id);
    if (p.docId != null && _uid != null) _write(_saved.setSaved(_uid!, 'project', p.docId!, saved));
    refresh();
  }

  void openChat(TChatThread thread) {
    activeChatId = thread.docId;
    activeChatOtherUid = thread.otherUid;
    activeChatTitle = thread.otherName;
    chats.clear();
    unawaited(_chatSub?.cancel() ?? Future.value());
    _chatSub = WatchMessages(messageRepository)(thread.docId).listen((list) {
      chats..clear()..addAll(list.map((m) => TChat(
            m.text, m.senderId == _uid, timeLabel(m.createdAt),
            docId: m.id, senderId: m.senderId,
          )));
      notifyListeners();
    }, onError: (_) {});
    notifyListeners();
  }

  Future<void> startChatWith(TMember member) async {
    final uid = _uid;
    if (uid == null || member.uid == null) return;
    try {
      final chatId = await StartChat(messageRepository)(
        myUid: uid, myName: name, otherUid: member.uid!, otherName: member.name,
      );
      openChat(TChatThread(chatId, member.name, '', otherUid: member.uid));
    } catch (_) {}
  }

  void sendMessage(String value) {
    chats.add(TChat(value, true, 'Now', senderId: _uid));
    final chatId = activeChatId;
    if (chatId != null && _uid != null) {
      _write(SendMessage(messageRepository)(chatId: chatId, senderId: _uid!, text: value));
      final other = activeChatOtherUid;
      if (other != null && other != _uid) {
        _notify(other, '$name sent you a message', route: '/messages');
      }
    }
    refresh();
  }

  void addPortfolio(String title, {String description = '', String imageUrl = ''}) {
    if (!portfolio.contains(title)) portfolio.add(title);
    portfolioDetails[title] = description;
    portfolioImages[title] = imageUrl;
    final uid = _uid;
    if (uid != null) {
      _write(_portfolioRepo.add(uid, title, description, imageUrl: imageUrl)
          .then((id) { _portfolioDocIds[title] = id; }));
    }
    refresh();
  }
  void removePortfolio(String title) {
    portfolio.remove(title);
    portfolioDetails.remove(title);
    portfolioImages.remove(title);
    final docId = _portfolioDocIds.remove(title);
    if (docId != null && _uid != null) _write(_portfolioRepo.remove(_uid!, docId));
    refresh();
  }

  void fileReport(String topic, {String targetType = '', String targetId = ''}) {
    final local = TReport(nextId(), topic, reporterId: _uid);
    reports.insert(0, local);
    final uid = _uid;
    if (uid != null) {
      _write(_reports.createReport(reporterId: uid, topic: topic, targetType: targetType, targetId: targetId)
          .then((id) { local.docId = id; }));
    }
    refresh();
  }
  void toggleReport(TReport report) {
    report.resolved = !report.resolved;
    if (report.docId != null) _write(_reports.setResolved(report.docId!, report.resolved));
    refresh();
  }

  void _notify(String uid, String title, {String route = '/notifications'}) {
    if (uid == _uid) alerts.insert(0, title);
    _write(_notifications.add(uid, title, route: route));
  }
  void markAlertsRead() {
    alerts.clear();
    if (_uid != null) _write(_notifications.markAllRead(_uid!));
    refresh();
  }
}
