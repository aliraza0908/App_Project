# Talaash · Student Talent Marketplace

Talaash connects students with clients: students showcase gigs and
portfolios, clients post projects, and applications, chat, and
notifications all run on **real data** — there is no demo or seed
content. A new account starts with empty lists and empty states, and
everything is read from Cloud Firestore in real time.

**Live web demo:** https://aliraza0908.github.io/App_Project/

## Highlights

- **58 screens** across three journeys: Student, Client, and Admin
  (full list in [SCREEN_INVENTORY.md](SCREEN_INVENTORY.md)).
- **Design:** December 2026 redesign — deep navy, electric teal and
  gold, simple and clean. Profiles follow the LinkedIn structure with
  a clean header, counts below it, and zero counts hidden.
- **Authentication:** email/password with email verification and
  password reset, plus Google and GitHub sign-in. Apple sign-in is
  implemented in code and needs an Apple Developer account and the
  Apple provider enabled in Firebase Console before it can complete.
  First-time social users choose Student or Client before their
  profile is created; **admin is never self-selected**.
- **Verified students:** student accounts require a university email
  (`.edu.pk` domain, lookalikes rejected) — enforced in app logic and
  covered by tests. Clients may register with any email.
- **Admin allowlist:** admin access is granted only to emails listed
  in the Firestore document `config/admins` (`emails` array, managed
  in Firebase Console) or accounts with `users/{uid}.role = 'admin'`.
  The allowlist is enforced in both the app and `firestore.rules`.
- **Media uploads:** images upload to Cloudinary (unsigned preset,
  configured in `lib/core/config/cloudinary_config.dart`).
- **Manual escrow:** funding is handled via JazzCash/Easypaisa. The
  payer submits the Transaction ID (TID) and an optional screenshot,
  the payment enters `pending_verification`, and an admin verifies it
  to `funded` or rejects it back to `pending` with a note. Card
  payments (Stripe) are a future, disabled option until a backend
  exists.
- **Talent matching** is rule-based and explainable, not an AI model.
- **Architecture:** MVVM + Clean Architecture, feature-first. Details
  and presentation talking points are in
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

Firebase config is already in the repo:

- `lib/firebase_options.dart` — client config (project `talaash-79c42`)
- `android/app/google-services.json`
- `firebase.json` — points at the Firestore rules file

### Deploying Firestore rules

`firestore.rules` lives in the repo root. Whenever the rules change,
deploy them, otherwise new collections will return
`permission-denied`:

```powershell
firebase deploy --only firestore:rules
```

or paste the file's contents into Firebase Console → Firestore
Database → Rules and publish.

### First run

1. Open the app → choose a role (Student/Client) → sign up.
2. A verification email arrives; click the link, come back, and tap
   "I have verified my email".
3. The feed, gigs, and projects will be empty — that is correct.
   Create the first post, gig (My Gigs → Create new gig), or project,
   then sign in with a second account to see the same data from the
   other side.

## Architecture (short)

```
lib/
  main.dart            # composition root (manual DI)
  core/                # theme, router (58 routes), validators, utils
  features/
    auth/ gigs/ applications/ messages/
                       # full Clean Architecture:
                       #   domain/ (entities, use cases, repo interfaces)
                       #   data/   (DTOs, Firestore datasources, repo impls)
                       #   presentation/ (ViewModels + screens)
    student/ client/ admin/   # presentation screens
  data/                # TalaashStore (shared state) + secondary repositories
  shared/              # reusable widgets + presentation models
```

The full explanation and data-flow diagram are in
[ARCHITECTURE.md](ARCHITECTURE.md).

## Data and security

- Collections: `users`, `gigs`, `projects`, `posts`, `applications`
  (+ `milestones`), `chats` (+ `messages`), `reviews`, `reports`,
  `endorsements`, `follows`, `premiumSubscriptions`, `config`
  (admin allowlist), and per-user
  subcollections (`gigs`, `notifications`, `portfolio`, `saved`,
  `relations`). The schema table is in ARCHITECTURE.md, Section 5.
- `firestore.rules`: signed-in reads for public listings, owner-only
  writes, participant-only chats, and server-side validation for
  gigs, projects, and posts.
- Only UI preferences (theme/settings toggles) live on-device in
  `shared_preferences` — content is never seeded locally.

## Product features

- **Teacher-endorsed skills**: a student requests an endorsement for
  one skill; the named teacher (or an admin) approves it and an
  endorsed-skill badge appears on the profile. Nobody can endorse
  themselves — enforced in app logic and `firestore.rules`.
- **Seller levels** (New Seller / Rising Talent / Pro Seller) are
  computed from real completed orders and review ratings, shown on
  profiles, talent cards and gig pages. Levels are never self-set.
- **Gig packages**: every gig carries Basic / Standard / Premium
  tiers (price, delivery days, revisions, features). Buyers pick a
  package when applying; the order amount follows the package.
- **Social layer**: followers/following, post reposts with original
  attribution, profile view counts, endorsement counts, and skill
  alerts (a new gig/project writes a notification to members whose
  skills match).
- **Gig analytics** for sellers: real views, applications, saves and
  conversion rate per gig.
- **Order milestones** inside order chat: propose, accept/decline,
  complete — only the two order participants.
- **Talaash Premium** (Monthly PKR 999 / Semester PKR 2,499): plan
  selection plus manual JazzCash/Easypaisa payment; an admin verifies
  the Transaction ID and activates it, the same honest pattern as
  escrow. No fake or automatic charge.
- **Push notifications**: the client (FCM token, foreground display,
  tap routing) is complete and `functions/index.js` contains the
  sender triggered by notification documents. Deploying the sender
  needs the Firebase Blaze plan (or any always-on backend); until
  then in-app notifications work and pushes do not send.
- **Automated JazzCash/Easypaisa gateway**: `MerchantWalletGateway`
  is ready behind a backend URL (`--dart-define=JAZZCASH_BACKEND_URL=...`).
  Activation needs a merchant account, which only the account owner
  can open, plus a backend holding the merchant secret. Until then
  the manual TID escrow flow is the live payment path.

## Documentation

- [docs/PROJECT_REPORT.md](docs/PROJECT_REPORT.md) — final project report
- [docs/SRS.md](docs/SRS.md) — requirements specification
- [docs/USER_MANUAL.md](docs/USER_MANUAL.md) — student/client/admin guide
- [docs/TESTING_REPORT.md](docs/TESTING_REPORT.md) — 97 automated tests + manual cases
- [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) — web deploy, rules, admin setup
- [SCREEN_INVENTORY.md](SCREEN_INVENTORY.md) — all 58 routes
- [PRIVACY_POLICY.md](PRIVACY_POLICY.md)

## Status and limitations

- The web build is live (link above) and the app has been verified
  end to end on web: sign-up, email verification, password reset,
  Google sign-in, and Cloudinary image upload.
- Apple sign-in needs a paid Apple Developer account before it can
  complete; the button and code path are already in place.
- A Play Store release needs a Google Play developer account and a
  release keystore, which intentionally does not live in this repo.
- No automated Firestore backup on the free (Spark) plan — scheduled
  backups need Blaze; `tools/firestore_backup.py` is the tested
  manual export/verify/restore procedure until then.
- Crashlytics does not support Flutter Web; global error reporting
  to an admin-read `error_logs` collection runs instead.
- The light load test (175 requests, 0 errors) does not guarantee
  1,000 concurrent users; capacity analysis and required pagination
  work are in `docs/TESTING_REPORT.md` Section 4.
