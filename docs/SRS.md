# Talaash — Software Requirements Specification (SRS)

**Project:** Talaash — Student Talent Marketplace
**Version:** 1.0 (Final Year Project submission)
**Date:** December 2026
**Live web build:** https://aliraza0908.github.io/App_Project/
**Backend:** Firebase project `talaash-79c42` (Authentication, Cloud Firestore, Cloud Messaging)

---

## 1. Introduction

### 1.1 Purpose
This document specifies the functional and non-functional requirements of
Talaash, a marketplace that connects university students with clients who
need freelance services. It is the reference against which the implemented
system (58 screens, Flutter + Firebase) was built and tested.

### 1.2 Scope
Talaash combines two ideas in one product:

- A **freelance marketplace** (like Fiverr): students publish gigs with
  priced packages, clients post projects, both sides apply, chat, agree
  milestones, and pay through an escrow-style flow.
- A **professional network** (like LinkedIn): profiles with skills,
  portfolio, connections/followers, a post feed, and teacher-endorsed
  skills that carry institutional trust.

The defining difference from global platforms is **verified student
identity**: student accounts require a university email address
(`.edu.pk`), and skill endorsements come from named teachers, not
anonymous peers.

### 1.3 Definitions
| Term | Meaning |
|---|---|
| Gig | A service listing published by a student, with Basic/Standard/Premium packages |
| Project | A job brief posted by a client that students apply to |
| Escrow | Client funds held by the platform until work is delivered and released |
| TID | Transaction ID of a JazzCash/Easypaisa transfer, used for manual verification |
| Endorsement | A teacher's approval of one specific skill on a student's profile |
| Seller level | New Seller / Rising Talent / Pro Seller, computed from real order history |

## 2. Actors

| Actor | Description | How access is granted |
|---|---|---|
| Student | University student offering services; publishes gigs, applies to projects, builds profile/portfolio | Self-registration with a `.edu.pk` email only |
| Client | Individual or business hiring students; posts projects, funds escrow | Self-registration with any valid email |
| Admin | Platform operator; verifies payments, moderates content, manages users, decides endorsement/premium queues | Never self-selected. Granted only via the Firestore allowlist document `config/admins` (list of emails) or `users/{uid}.role = 'admin'`, set in Firebase Console |
| Teacher (endorser) | A named teacher who approves or rejects a student's skill-endorsement request | Acts through an account named in the request; an admin can also decide the queue |

## 3. Functional Requirements

### 3.1 Authentication and access (all roles)
- **FR-A1** Register and sign in with email/password, with email
  verification before full access.
- **FR-A2** Password reset by email; the app never reveals whether an
  address is registered (anti-enumeration wording).
- **FR-A3** Social sign-in with Google and GitHub; Apple sign-in is
  implemented in code and activates once an Apple Developer account and
  the Firebase Apple provider are enabled. First-time social users choose
  Student or Client before their profile is created; admin is never an
  option in the UI.
- **FR-A4** Student registration (including social sign-up choosing the
  Student role) is rejected unless the email domain is `.edu.pk` or a
  subdomain of it. Lookalike domains are rejected.
- **FR-A5** Admin access is granted only to emails on the
  `config/admins` allowlist (checked in app logic and in
  `firestore.rules`) or accounts whose stored role is `admin`.
- **FR-A6** Account deletion from Settings, with password confirmation.

### 3.2 Student
- **FR-S1** LinkedIn-style profile: headline, about, skills, semester,
  portfolio projects, followers/following, profile views, endorsement
  badges and seller level. Zero counts are hidden rather than shown as
  "0"; counts sit below a clean profile header.
- **FR-S2** Create, edit and delete gigs. Every gig carries three
  packages (Basic/Standard/Premium) with price, delivery days, revisions
  and feature lists; package prices must increase across tiers.
- **FR-S3** Discover gigs and open projects; search with synonym-aware
  suggestions; filter by category and budget; sort by price.
- **FR-S4** Apply to a gig/project with a proposal and a chosen package;
  track application status in My Applications.
- **FR-S5** Social feed: create posts (with Cloudinary-hosted images),
  like, comment, save/bookmark, repost with original attribution.
- **FR-S6** People discovery, connections and follow/unfollow.
- **FR-S7** One-to-one chat with clients, including order milestones
  (propose → accept/decline → complete) inside the order conversation.
- **FR-S8** Request a teacher endorsement for one skill; the endorsed
  badge appears only after approval. A student can never endorse
  themselves or decide their own request.
- **FR-S9** Gig analytics: real views, applications, saves and
  conversion rate per gig.
- **FR-S10** Seller level computed from completed orders and reviews:
  Rising Talent needs 3+ completed orders and 4.5+ average rating;
  Pro Seller needs 10+ orders, 5+ reviews and 4.7+. Levels are never
  self-set.
- **FR-S11** Talaash Premium subscription (Monthly PKR 999 / 30 days,
  Semester PKR 2,499 / 120 days) paid manually via JazzCash/Easypaisa
  TID and activated by an admin after verification. A user can never
  self-activate premium.
- **FR-S12** In-app notifications, including skill alerts when a new
  gig/project matches the student's skills; saved items; settings
  (theme, notification preferences).

### 3.3 Client
- **FR-C1** Post, edit and delete projects with category, budget and
  description; manage them in My Projects.
- **FR-C2** Talent search with filters (skills, budget, semester) and
  talent profiles showing seller level, endorsements and reviews.
- **FR-C3** Explainable talent matching: a rule-based score over skill
  relevance and budget fit (not a trained AI model), with the reasons
  shown to the user. Lowest price alone never wins.
- **FR-C4** Shortlist talent; review applications received;
  accept/shortlist/reject applicants in the hiring workspace.
- **FR-C5** Chat with students; agree and track order milestones.
- **FR-C6** Fund escrow for an order via JazzCash/Easypaisa: the app
  shows the receiving account details, the client submits the TID (and
  optionally a payment screenshot), and the payment enters
  `pending_verification` until an admin verifies it.
- **FR-C7** Payments overview showing order/payment states:
  `pending → pending_verification → funded → released` (or `refunded`).
  No other transitions are permitted.
- **FR-C8** Leave a review after a completed order; reviews feed the
  student's rating and seller level.

### 3.4 Admin
- **FR-AD1** Dashboard with platform counts from live data.
- **FR-AD2** User management: list users, open user details, moderate
  accounts.
- **FR-AD3** Content moderation for posts and projects; reports center
  for user-submitted safety reports.
- **FR-AD4** Payment verification queue: verify a submitted TID to move
  escrow to `funded`, or reject it back to `pending` with a note.
- **FR-AD5** Endorsements & Premium queue: approve/reject teacher
  endorsement requests and activate premium subscriptions after TID
  verification.
- **FR-AD6** Platform settings screen.

### 3.5 Teacher (endorser)
- **FR-T1** Receive an endorsement request naming the teacher, the
  student and one skill.
- **FR-T2** Approve or reject the request. Only the named endorser or an
  admin may decide; the student never can (enforced in app logic and
  Firestore rules).

## 4. Non-Functional Requirements

- **NFR-1 Real data only.** No seed/demo content. A new account starts
  with empty lists and honest empty states; all content is read from
  Cloud Firestore in real time.
- **NFR-2 Security.** Firestore rules enforce: signed-in reads for
  public listings, owner-only writes, participant-only chats, admin-only
  moderation and payment verification, and server-side field validation
  for gigs, projects and posts. Premium activation and escrow funding
  cannot be performed by the paying user.
- **NFR-3 Architecture.** MVVM + Clean Architecture, feature-first
  (domain / data / presentation for auth, gigs, applications, messages;
  presentation screens for student, client, admin). Manual dependency
  injection in `main.dart`.
- **NFR-4 Platforms.** One Flutter codebase for Android and Web. The web
  build is deployed at https://aliraza0908.github.io/App_Project/.
- **NFR-5 Usability.** Consistent design system (deep navy, electric
  teal, gold), professional English throughout the app, form validation
  with clear error messages, loading/empty/error states on lists.
- **NFR-6 Compatibility.** Runs on the group's existing Flutter/Dart
  versions (Dart `>=3.11.0 <4.0.0`); pinned dependencies avoid forcing a
  Flutter upgrade on team members.
- **NFR-7 Media.** Images upload to Cloudinary via an unsigned preset;
  if upload is unavailable the app fails cleanly with a message instead
  of crashing or saving broken links.
- **NFR-8 Notifications.** In-app notifications work today. Push (FCM)
  client code and the Cloud Function sender are complete; sending
  requires the Firebase Blaze plan (see Limitations in the project
  report).

## 5. Use Cases

| ID | Use case | Primary actor | Main flow (summary) |
|---|---|---|---|
| UC-01 | Register as student | Student | Choose role → sign up with `.edu.pk` email → verify email → onboarding → student home |
| UC-02 | Register as client | Client | Choose role → sign up → verify email → client home |
| UC-03 | Social sign-in | Student/Client | Google/GitHub (Apple when enabled) → first time: choose role → profile created |
| UC-04 | Publish a gig | Student | My Gigs → Create gig → details + 3 packages → publish → visible in Discover |
| UC-05 | Post a project | Client | Post Project → brief + budget → visible to students |
| UC-06 | Apply to gig/project | Student | Open listing → choose package → proposal → status in My Applications |
| UC-07 | Hire a student | Client | Applications Received → accept → hiring workspace → chat + milestones |
| UC-08 | Fund escrow | Client | Payments → Fund Escrow → pay JazzCash/Easypaisa → submit TID → pending verification |
| UC-09 | Verify payment | Admin | Payment Verification → check TID → verify (funded) or reject with note |
| UC-10 | Complete order & review | Client/Student | Milestones completed → escrow released → client leaves review → seller level updates |
| UC-11 | Request endorsement | Student/Teacher | Student requests skill endorsement → teacher/admin approves → badge on profile |
| UC-12 | Buy Premium | Student/Admin | Choose plan → pay manually → submit TID → admin activates |
| UC-13 | Moderate content | Admin | Reports/Posts/Projects moderation → remove or dismiss |
| UC-14 | Chat | Student/Client | Messages → conversation → text + milestone proposals |
| UC-15 | Delete account | Student/Client | Settings → Delete account → password confirmation → account removed |

## 6. Constraints and Assumptions

- Payments are **manual** (JazzCash/Easypaisa TID + admin verification)
  because automated merchant gateways require a merchant account and a
  secret-holding backend; the gateway interface
  (`MerchantWalletGateway`) is implemented behind a backend URL for
  future activation.
- Apple sign-in requires a paid Apple Developer account ($99/year);
  Google Play release requires a Play developer account ($25). Both are
  code-ready, not yet purchased.
- Push notification sending requires the Firebase Blaze plan; in-app
  notifications are unaffected.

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
passing; load test results and method in `docs/TESTING_REPORT.md`
Section 4, k6 script in `tools/loadtest.js`.
