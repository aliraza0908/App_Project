# Talaash · Student Talent Marketplace

Talaash connects verified students with companies: students build a
CV-style profile, showcase gigs and portfolios, and apply to
opportunities with one click; companies post opportunities, search
talent by skill and city, and hire through a manual-escrow
marketplace. Everything runs on **real data** — there is no demo or
seed content. A new account starts with empty lists and empty states,
and everything is read from Cloud Firestore in real time.

Talaash is a LinkedIn + Fiverr combination built for Pakistani
students: professional profiles, feed, network and messaging on one
side; gig packages, orders, reviews and buyer briefs on the other.

**Live web demo:** https://aliraza0908.github.io/App_Project/
**Website:** https://talaash.microx.tech

## Highlights

- **76 screen routes** across three journeys: Student, Company, and
  Admin (route list is asserted by `test/app_routes_test.dart`).
- **Design:** deep navy, electric teal and gold, simple and clean.
  Profiles follow the LinkedIn structure — banner, photo overlapping
  the banner, headline, connections/followers, About, Experience,
  Education, Projects, Skills with endorsements, Featured, Activity.
  Zero counts are hidden; no fake numbers anywhere.
- **Authentication:** email/password with email verification and
  password reset, plus Google sign-in. GitHub sign-in button exists
  and needs the provider enabled in Firebase Console. Apple sign-in
  is implemented in code and needs an Apple Developer account before
  it can complete. Admin is never self-selected.
- **Verified students, two routes:** university email (`.edu.pk`
  domain, lookalikes rejected) **or** student-card photo with
  institute, degree, semester and roll number. Card accounts are
  approved manually by an admin (with a required reject reason the
  student sees), the roll number is unique per institute, and until
  approval the student can browse but cannot post, comment, connect,
  message or apply. Card images live in a private Storage path —
  owner and admin only, never a public link.
- **Companies are approved too:** a new company account stays
  pending and cannot publish opportunities, gigs or requests until
  an admin approves it, which keeps fake internships out.
- **Opportunities with safeguards:** scholarships, internships, jobs
  and gigs with a required future deadline (expired ones disappear),
  eligibility shown before applying (gender, province, city, CGPA,
  degree, semester range), ineligible applications blocked with the
  exact reason, a "never pay for an internship" warning, fee-bearing
  internships/scholarships rejected, first posts held for admin
  approval, and report + admin removal. Students get a personalized
  list (field, semester, university and skills first, with honest
  reason chips) and an application tracker: Applied → Viewed →
  Shortlisted → Accepted/Rejected.
- **Marketplace (Fiverr-style):** gig browse with category/search/
  sort, gig pages with gallery, Basic/Standard/Premium package tabs,
  FAQ and reviews with sub-scores; a 6-step create-gig wizard;
  checkout with extras and seller requirement questions; orders with
  timeline, delivery countdown, revisions, disputes and reviews;
  a seller dashboard with real earnings; and buyer briefs that
  sellers answer with offers.
- **Manual escrow:** payment is JazzCash/Easypaisa. The buyer
  submits the Transaction ID (TID); an admin verifies it to funded,
  and completion releases it. Duplicate TIDs and self-orders are
  blocked. There is no card checkout and none is claimed.
- **Social layer:** feed with reactions, comment sheets, reposts,
  polls and scheduled posts; connections with invitations; company
  follow with follower notifications (throttled, with mute);
  who-viewed-your-profile, skill endorsements from connections,
  weekly top projects, a daily skill prompt with streak, and an
  opt-in leaderboard — all from real activity only.
- **Referrals:** personal invite code/link, joined/verified counts,
  milestone badges and Premium days, anti-fake checks (same roll
  number, same device, suspicious signups flagged for admin review),
  and an opt-in leaderboard.
- **Verification checklist:** one screen shows every remaining step
  (email, student/company verification, profile completeness) with
  progress and an action button for each unfinished step.
- **Permanent account deletion:** password + type-DELETE
  confirmation, blocked while an order or escrow is active; personal
  data is deleted and only an anonymized payment ledger remains.
- **Admin:** verification queues (student cards, companies) with
  bulk approve, reports, escrow queue, a data center (users,
  applications — who applied where — opportunities, content) with
  CSV/JSON export (full, or anonymized with identifiers hashed and
  phone dropped), admin management with roles and per-admin
  permissions, and an audit log of admin views, exports and actions.
  Admin access comes from the Firestore `config/admins` allowlist or
  an admin role; a super admin manages other admins.
- **Safety:** report/block, phone number hidden unless the student
  opts in, upload type/size and magic-byte checks, ownership rules
  so nobody can edit another user's profile or posts, and strict
  email validation that rejects typo domains.
- **Matching** is rule-based and explainable, not an AI model.
- **Architecture:** MVVM + Clean Architecture, feature-first.
  Details and presentation talking points are in
  [ARCHITECTURE.md](ARCHITECTURE.md).

## Setup

Requirements: Flutter SDK (Dart `>=3.11.0 <4.0.0`, see
`pubspec.yaml`) and Android Studio / an emulator or physical device.

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

Current verified state (26 Dec 2026): `flutter analyze` 0 errors /
0 warnings, **279/279 tests pass**.

Firebase config is already in the repo:

- `lib/firebase_options.dart` — client config (project `talaash-79c42`)
- `android/app/google-services.json`
- `firebase.json` — points at the Firestore and Storage rules files

### Deploying Firestore and Storage rules

`firestore.rules` and `storage.rules` live in the repo root.
Whenever the rules change, deploy them, otherwise new collections
will return `permission-denied`:

```powershell
firebase deploy --only firestore:rules,storage
```

or paste each file's contents into Firebase Console (Firestore
Database → Rules, and Storage → Rules) and publish. Publish the
**complete** file and verify the tail (default-deny) before
confirming — a truncated paste silently drops protections.

> Status: the current rules in this repo are committed but **not yet
> published** to the live project (needs the project-owner account).
> Until they are published and the Storage bucket is enabled, do not
> hand the student-card signup build to real users — it fails closed.

### First run

1. Open the app → choose Student or Company → sign up. Students pick
   university email or student card; companies wait for admin
   approval before publishing.
2. A verification email arrives; click the link, come back, and tap
   "I have verified my email".
3. The feed, gigs and opportunities will be empty — that is correct.
   Create the first post or gig, then sign in with a second account
   to see the same data from the other side.

## Architecture (short)

```
lib/
  main.dart            # composition root (manual DI)
  core/                # theme, router (76 routes), validators, utils
  features/
    auth/ gigs/ marketplace/ opportunities/ applications/
    messages/ notifications/ company/ client/ admin/
    referral/ retention/ verification/ reviews/ media/ ai/
                       # feature-first; larger features keep
                       #   domain/ (entities, logic)
                       #   data/   (Firestore repositories)
                       #   presentation/ (ViewModels + screens)
    student/           # home, profile, network, explore, settings
  data/                # TalaashStore (shared state) + repositories
  shared/              # reusable widgets + presentation models
```

The full explanation and data-flow diagram are in
[ARCHITECTURE.md](ARCHITECTURE.md).

## Data and security

- Collections include `users`, `gigs`, `projects`, `posts`,
  `opportunities` (+ `applications`), `orders`, `briefs` (+
  `offers`), `reviews`, `chats` (+ `messages`), `connections`,
  `follows`, `referrals` (+ `referralCodes`), `rollClaims`,
  `reports`, `endorsements`, `profileViews`, `paymentTids`,
  `admin_logs`, `error_logs`, `config` (admin allowlist), and
  per-user subcollections (`notifications`, `saved`, `portfolio`,
  `relations`).
- `firestore.rules`: owner-only writes, participant-only chats,
  admin-only queues and data center, server-side validation for
  posts, gigs, opportunities and applications, and a default-deny
  tail. `storage.rules` keeps student-card images private to the
  owner and admins.
- Media uploads go to Cloudinary (unsigned preset, configured in
  `lib/core/config/cloudinary_config.dart`), except student cards,
  which use the private Storage path above.
- Only UI preferences live on-device in `shared_preferences` —
  content is never seeded locally.

## More product features

- **Teacher-endorsed skills**: a student requests an endorsement for
  one skill; the named teacher (or an admin) approves it and an
  endorsed-skill badge appears on the profile. Nobody can endorse
  themselves.
- **Seller levels** (New Seller / Rising Talent / Pro Seller) are
  computed from real completed orders and review ratings. Levels are
  never self-set, and a seller with no reviews shows "New seller",
  never a fake rating.
- **Gig analytics** for sellers: real views, applications, saves and
  conversion rate per gig.
- **Order milestones** inside order chat: propose, accept/decline,
  complete — only the two order participants.
- **Talaash Premium** (Monthly PKR 999 / Semester PKR 2,499): plan
  selection plus manual JazzCash/Easypaisa payment verified by an
  admin. No fake or automatic charge.
- **Push notifications**: the client (FCM token, foreground display,
  tap routing) is complete and `functions/index.js` contains the
  sender triggered by notification documents. Deploying the sender
  needs the Firebase Blaze plan (or any always-on backend); until
  then in-app notifications work and pushes do not send.
- **Interview scheduling**: companies invite students, who can
  respond or request another time. See the [interview scheduling
  flow](#interview-scheduling-flow) for the full lifecycle and setup.
- **Automated JazzCash/Easypaisa gateway**: `MerchantWalletGateway`
  is ready behind a backend URL
  (`--dart-define=JAZZCASH_BACKEND_URL=...`). Activation needs a
  merchant account, which only the account owner can open, plus a
  backend holding the merchant secret. Until then the manual TID
  escrow flow is the live payment path.

## Interview scheduling flow

Companies open **Schedule an interview**, choose a student, then pick
a date and local time for a 60-minute interview. Sending the invite
creates an invitation for the student. On the student interview
screen, the student can accept, decline, or request a different time.
A requested time is only applied after the company approves it.

The backend checks for overlapping bookings before saving a slot;
invited, accepted, and reschedule-requested interviews reserve their
scheduled time. Schedule changes and responses go through the
authenticated `manageInterview` Cloud Function. Either participant
can cancel an active interview from its details. Both participants
can review current and past interviews, filter history by status, and
open a calendar event from the details screen.

Invite, response, and cancellation events create in-app
notifications. The scheduled `sendInterviewReminders` function writes
a reminder for accepted interviews approximately 24 hours before the
start time. Deploy the Firestore rules and Cloud Functions for
server-side scheduling and reminders; Cloud Functions deployment
requires the Firebase Blaze plan:

```sh
firebase deploy --only firestore:rules,functions
```

## Documentation

- [docs/PROJECT_REPORT.md](docs/PROJECT_REPORT.md) — final project report
- [docs/SRS.md](docs/SRS.md) — requirements specification
- [docs/USER_MANUAL.md](docs/USER_MANUAL.md) — student/company/admin guide
- [docs/TESTING_REPORT.md](docs/TESTING_REPORT.md) — automated + manual cases
- [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) — web deploy, rules, admin setup
- [SCREEN_INVENTORY.md](SCREEN_INVENTORY.md) — screen inventory
- [PRIVACY_POLICY.md](PRIVACY_POLICY.md)

## Status and limitations

- The web build is live (link above). Email/password, verification,
  password reset, Google sign-in and Cloudinary upload are verified
  on web; the newest features are covered by the 279-test suite and
  still need a final on-device pass with the team.
- Firestore/Storage rules in this repo are not yet published (see
  above); private-field enforcement and student-card storage go
  live only after that publish and bucket setup.
- GitHub sign-in needs its provider enabled; Apple sign-in needs a
  paid Apple Developer account. Both buttons and code paths exist.
- A Play Store release needs a Google Play developer account and a
  release keystore, which intentionally does not live in this repo.
- No automated Firestore backup on the free (Spark) plan — scheduled
  backups need Blaze; `tools/firestore_backup.py` is the tested
  manual export/verify/restore procedure until then.
- Crashlytics does not support Flutter Web; global error reporting
  to an admin-read `error_logs` collection runs instead.
- Pagination and server-side search must be finished before a large
  public launch; the light load test does not guarantee 1,000
  concurrent users (see `docs/TESTING_REPORT.md`).
