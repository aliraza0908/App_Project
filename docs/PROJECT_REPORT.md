# Talaash — Student Talent Marketplace
## Final Year Project Report

**Live system:** https://aliraza0908.github.io/App_Project/
**Platforms:** Android and Web (single Flutter codebase)
**Backend:** Firebase (`talaash-79c42`) — Authentication, Cloud
Firestore, Cloud Messaging; Cloudinary for media

---

## Abstract

Talaash is a student talent marketplace that combines a freelance
marketplace with a professional network. University students publish
service gigs with priced packages, build LinkedIn-style profiles with
portfolios and teacher-endorsed skills, and apply to client projects.
Clients post projects, search talent with explainable matching, chat,
agree milestones, and pay through an escrow flow based on
JazzCash/Easypaisa with admin verification. Student identity is
verified by requiring a university (`.edu.pk`) email, addressing the
trust problem that keeps local clients from hiring students online.
The system comprises 58 screens across student, client and admin
journeys, is built with MVVM + Clean Architecture on Flutter and
Firebase, runs entirely on real data with no seed content, and is
covered by 97 automated tests plus a manual test programme.

## 1. Introduction

### 1.1 Problem statement
Pakistani university students have marketable skills — development,
design, writing, video — but no trusted local channel to sell them.
Global platforms (Fiverr, Upwork) are crowded, pay through channels
many students cannot access, and give a new student no credibility
signal. Local clients, meanwhile, hesitate to pay an unknown student
in advance, and students hesitate to work without payment security.
Both sides lack: (1) verified identity, (2) a credibility signal tied
to the student's institution, and (3) a payment mechanism that works
with local wallets (JazzCash/Easypaisa) and protects both parties.

### 1.2 Objectives
1. Verify student identity through university email (`.edu.pk`).
2. Let students sell services as packaged gigs and apply to client
   projects, with chat and milestones.
3. Give clients explainable talent matching and escrow-protected
   payment using local wallets.
4. Build credibility through teacher-endorsed skills, reviews and
   automatically computed seller levels.
5. Ship one codebase for Android and Web, on real data only, with
   admin moderation and payment verification.

### 1.3 Scope
In scope: authentication (email, Google, GitHub; Apple code-ready),
student/client/admin journeys (58 screens), gigs with packages,
projects and applications, social feed and connections, chat with
milestones, manual escrow, premium subscriptions, endorsements,
analytics, notifications, moderation. Out of scope for this release:
automated payment gateway settlement, iOS App Store release, and
trained ML matching (matching is rule-based and explainable by design).

## 2. Existing Systems

| Aspect | Fiverr | LinkedIn | Talaash |
|---|---|---|---|
| Core model | Gig marketplace | Professional network | Both, student-focused |
| Identity | Self-declared | Self-declared | University email verified (`.edu.pk`) |
| Credibility | Reviews, seller levels | Endorsements (peer) | Teacher endorsements + reviews + seller levels |
| Payments | Cards/PayPal escrow | None | JazzCash/Easypaisa escrow, admin-verified TID |
| Local fit | Payout access hard for students | No hiring transaction | Built for Pakistani students/clients |
| Cost to start | Commission on orders | Premium subscription | Free; optional Premium PKR 999/month |

Talaash deliberately borrows Fiverr's packaged gigs and seller levels
and LinkedIn's profile structure and endorsements, then adds the two
things neither provides locally: institutional identity verification
and local-wallet escrow.

## 3. Methodology

The project followed an iterative, feature-first approach. Each
feature (auth, gigs, applications, messages, payments, product
features) was built end-to-end — domain rules, Firestore data layer,
screens — then verified against the live backend with real accounts
before the next feature started. Design iterated on stakeholder
feedback, settling on a deep navy / electric teal / gold identity with
a clean LinkedIn-style profile. A strict "real data only" rule was
kept throughout: no seed or demo content, empty states instead, so
every screen demonstrated is the production behaviour. Money and
trust rules (escrow transitions, endorsement decisions, premium
activation, seller levels) were extracted into pure domain logic and
unit-tested first.

## 4. System Architecture

### 4.1 Overview
Talaash uses **MVVM + Clean Architecture**, feature-first:

```
lib/
  main.dart            # composition root (manual dependency injection)
  core/                # theme, router (58 routes), validators, config
  features/
    auth/ gigs/ applications/ messages/ payments/ product/ ...
                       # domain/  entities, use cases, repository interfaces
                       # data/    DTOs, Firestore datasources, repo impls
                       # presentation/ ViewModels + screens
    student/ client/ admin/   # journey screens
  data/                # shared store + secondary repositories
  shared/              # reusable widgets + presentation models
```

### 4.2 Layers
- **Presentation (View + ViewModel):** screens render state and forward
  intents; ViewModels hold screen state and call use cases. Widgets
  never talk to Firestore directly.
- **Domain:** entities and pure business rules — escrow state machine,
  seller-level thresholds, package validation, endorsement decision
  rights, premium pricing/expiry, match scoring. This layer has no
  Flutter or Firebase imports, which is why it is directly unit-tested.
- **Data:** repository implementations over Cloud Firestore and
  Firebase Authentication; DTO mapping isolates the app from document
  shapes.

### 4.3 Backend and security
Firebase Authentication handles identity (email/password, Google,
GitHub, Apple-ready). Cloud Firestore stores `users`, `gigs`,
`projects`, `posts`, `applications` (+ `milestones`), `chats`
(+ `messages`), `reviews`, `reports`, `endorsements`, `follows`,
`premiumSubscriptions`, `config`, and per-user subcollections.
`firestore.rules` is the enforcement boundary: signed-in reads for
public listings, owner-only writes, participant-only chats,
admin-only moderation and payment verification, and server-side field
validation. Admin rights come from the `config/admins` email
allowlist, checked both in the app and in the rules, so they cannot be
forged from the client. Images upload to Cloudinary via an unsigned
preset. FCM provides push infrastructure (sender deployment pending
the Blaze plan).

### 4.4 Key design decisions
- **Manual escrow first:** automated JazzCash/Easypaisa settlement
  needs a merchant account and a secret-holding backend. Rather than
  fake it, the live flow is TID submission + admin verification, with
  the gateway interface (`MerchantWalletGateway`) ready behind a
  backend URL.
- **Explainable matching:** a transparent rule-based score (skills,
  budget) with reasons shown, instead of an unexplainable model.
- **Zero counts hidden:** new profiles do not display "0 followers";
  counts appear when they become meaningful.

## 5. Features

**Student:** `.edu.pk`-verified account; LinkedIn-style profile with
portfolio, followers, endorsements and seller level; gigs with
Basic/Standard/Premium packages; discovery with search synonyms,
filters and sorting; applications; feed (posts, likes, comments,
saves, reposts); people discovery and connections; chat with order
milestones; teacher endorsement requests; gig analytics (views,
applications, saves, conversion); Premium subscription; skill-match
notifications.

**Client:** project posting and management; talent search with
filters; explainable recommendations; shortlisting; application
review and hiring workspace; chat and milestones; escrow funding via
JazzCash/Easypaisa TID; payments overview; post-order reviews.

**Admin:** dashboard; user management; post/project moderation;
reports center; payment verification queue; endorsements & premium
queue; platform settings. Access via allowlist only.

**Platform:** 58 screens; navy/teal/gold design system; email
verification and password reset; Google/GitHub sign-in (Apple
code-ready); Cloudinary media; in-app notifications; account deletion.

## 6. Testing Summary

97 automated tests in 16 files pass (`flutter test`, verified
21 December 2026), covering access rules (`.edu.pk`, admin allowlist),
all 58 routes, escrow transitions and TID validation, seller levels,
gig packages, endorsement rights, premium pricing/activation,
milestones, matching, search/filters, social-auth flows, media-upload
failure handling, and model/validation rules. A 28-case manual
programme against the live build covers end-to-end journeys for all
three roles. Known gaps — no automated integration tests and no
Firestore-rules unit-test suite — are documented honestly in
`docs/TESTING_REPORT.md`.

## 7. Limitations

- **Payments are manual.** Escrow and Premium rely on TID submission
  and admin verification until a JazzCash/Easypaisa merchant account
  and backend are in place; verification speed depends on the admin.
- **Apple sign-in** is implemented but cannot complete without a paid
  Apple Developer account ($99/year) and the Firebase Apple provider.
- **Google Play release** needs a Play developer account ($25) and a
  release keystore; the app currently runs via direct Android builds
  and the live web deployment.
- **Push notifications** do not send until the Cloud Function sender
  is deployed, which requires the Firebase Blaze plan; in-app
  notifications work.
- **Auth emails** still send from Firebase's default domain until
  custom SMTP/domain verification is completed (sender name already
  set to "Talaash"; guide in `docs/EMAIL_SENDER_SETUP.md`).
- **Matching is rule-based**, not a trained model; quality depends on
  profile completeness.
- Load testing is light only (175 requests, 0 errors); that does not
  guarantee 1,000 concurrent users. Capacity analysis, required
  pagination work and ready k6 scenarios are in
  `docs/TESTING_REPORT.md` Section 4.
- **No automated database backup on the free plan.** Scheduled
  Firestore backups need Blaze; a tested manual export/verify/restore
  procedure (`tools/firestore_backup.py`) is the interim safeguard.
- **No Crashlytics on web.** It does not support Flutter Web; global
  error reporting to an admin-read log is implemented instead.

## 8. Future Work

1. Automated JazzCash/Easypaisa merchant gateway + backend, replacing
   manual TID verification; card payments thereafter.
2. Deploy push sender on Blaze; enable Apple sign-in and Play Store
   release.
3. Firestore-rules unit tests and automated integration tests.
4. Trained recommendation model once real order data exists.
5. Payout scheduling and institutional (university) admin dashboards.
   (Dispute resolution and escrow reconciliation were implemented
   21 December 2026.)
6. Custom-domain auth email sender completion.

## 9. Conclusion

Talaash demonstrates a complete, working student marketplace —
verified identity, packaged gigs, explainable matching, local-wallet
escrow, teacher endorsements and admin operations — in one Flutter
codebase running on real Firebase data, live on the web, with tested
money/trust rules and honestly documented limitations.

## References

1. Flutter documentation — https://docs.flutter.dev
2. Firebase Authentication & Cloud Firestore documentation —
   https://firebase.google.com/docs
3. Firestore Security Rules — https://firebase.google.com/docs/firestore/security/get-started
4. Cloudinary upload API — https://cloudinary.com/documentation
5. Fiverr — https://www.fiverr.com (existing-system comparison)
6. LinkedIn — https://www.linkedin.com (existing-system comparison)
7. Project documents: `docs/SRS.md`, `docs/USER_MANUAL.md`,
   `docs/TESTING_REPORT.md`, `docs/DEPLOYMENT.md`,
   `SCREEN_INVENTORY.md`, `PRIVACY_POLICY.md`

## Deep code review improvements (20 December 2026)

A 12-point review was verified against the actual code. Note: the
review mentioned SQL tables and Row Level Security — Talaash has no
SQL database; it runs on Firestore, where the equivalent is
**Firestore Security Rules** (`firestore.rules`, default-deny,
owner/role/participant-based, banned-user write block, immutable
admin logs). Implemented and tested: banned-account restriction on
every login path and app entry; profile education/certificates/
achievements with an 8-section completion indicator and real profile
views; feed post editing, search, role/kind filters, report-post and
client-side spam guard; network people-you-may-know using a
**Graph + BFS** over the follow graph with mutual-connection counts,
skills/institute signals and a bounded-heap **TopK (priority queue)**
selection; messaging read receipts, unread counts, deterministic
conversation ids (no duplicates), soft message delete and block user;
on-device AI helpers with input validation and client-side rate
limiting (no external AI model is claimed); admin ban/unban, reports
with post removal, transaction monitoring and immutable admin
activity logs. Payments remain the manual JazzCash/Easypaisa TID
escrow verified by an admin — the real path until a merchant account
and secret-holding backend exist; the automated gateway structure is
ready but not active, and no mock is presented as real. DSA used where
practical: HashMap/Set adjacency and dedup, BFS, sorting for ranked
search, TopK heap for recommendations/matching. Test suite: 89/89
passing at that point; load test results and method in `docs/TESTING_REPORT.md`
Section 4, k6 script in `tools/loadtest.js`.

## Long-term real-user readiness (21 December 2026)

Five checks for running with real users over time, with honest limits:

1. **Backup & recovery.** Firestore scheduled backups and managed
   export/import require the Blaze (paid) plan; on the current Spark
   plan there is no automated backup and none is claimed.
   `tools/firestore_backup.py` provides the interim manual procedure
   (export all collections + subcollections to timestamped JSON with
   manifest/checksum, verify by re-reading, restore with dry-run
   first). The cycle was tested on a synthetic export; the first live
   backup needs the project owner's token and must be taken and
   verified by the owner, then repeated until Blaze scheduled
   backups replace it.
2. **Monitoring.** Firebase Crashlytics does not support Flutter Web
   (Android/iOS/macOS only), so it is not claimed for the live web
   build. Global error handlers now report structured, bounded
   entries to the console and an admin-read `error_logs` collection.
   Android Crashlytics steps are documented for the Android release.
3. **Scalability.** Zero errors on the measured 175-request light
   test does **not** guarantee 1,000 concurrent users. Capacity was
   analysed from Firestore quotas and the app's actual read pattern
   (whole-collection listeners on sign-in): reads bind first, the
   free tier covers roughly 70 sessions/day at campus-pilot size and
   only ~10/day at 1,000 registered users; Blaze removes the hard
   stop for a few dollars a month at that scale. Paginating the
   listeners and moving search/ranking server-side is required
   before public launch. `tools/loadtest.js` carries ready
   100/500/1,000-user, spike and endurance k6 scenarios for a
   self-owned production deployment; they were not run against
   shared GitHub Pages/Firebase infrastructure.
4. **Privacy.** Account deletion (after re-authentication) now
   removes profile, private payout data, posts, gigs, projects,
   follows, reviews, endorsements, own reports, unpaid Premium
   requests, pending applications, own likes and sent message text.
   Escrow/Premium financial records are retained for reconciliation
   and dispute history, and that retention — plus comments,
   delivered notifications and Cloudinary media removable by an
   admin on request — is disclosed in the app and the privacy
   policy. Account recovery (forgot password) is verified.
5. **Payment security.** Admin transaction monitoring shows a live
   escrow reconciliation (verified inflow accounted as held +
   payout pending + paid out + refunded) and names anomalies.
   Either party can dispute while money is held; an open dispute
   freezes release/refund/payout in app logic and Firestore rules
   until an admin resolves it (release / refund / keep) with a
   note both parties can read, recorded in the admin log.

Test suite after these changes: 97/97 passing; with the later sign-up and search fixes the suite is 112/112 passing (re-verified 24 Dec 2026, incl. advancement-feature tests).
