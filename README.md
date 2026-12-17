# Talaash · Student Talent Marketplace

Talaash connects students with clients: students showcase gigs and
portfolios, clients post projects, and applications, chat, and
notifications all run on **real data** — there is no demo or seed
content. A new account starts with empty lists and empty states, and
everything is read from Cloud Firestore in real time.

**Live web demo:** https://talaash-app-amber.vercel.app

## Highlights

- **52 screens** across three journeys: Student, Client, and Admin
  (full list in [SCREEN_INVENTORY.md](SCREEN_INVENTORY.md)).
- **Authentication:** email/password with email verification and
  password reset, plus Google sign-in. Apple sign-in is implemented in
  code and needs an Apple Developer account and the Apple provider
  enabled in Firebase Console before it can complete. First-time
  social users choose Student or Client before their profile is
  created; **admin is never self-selected** and is assigned only in
  Firebase Console (`users/{uid}.role = 'admin'`).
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
  core/                # theme, router (52 routes), validators, utils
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

- Collections: `users`, `gigs`, `projects`, `posts`, `applications`,
  `chats` (+ `messages`), `reports`, and per-user subcollections
  (`gigs`, `notifications`, `portfolio`, `saved`, `relations`). The
  schema table is in ARCHITECTURE.md, Section 5.
- `firestore.rules`: signed-in reads for public listings, owner-only
  writes, participant-only chats, and server-side validation for
  gigs, projects, and posts.
- Only UI preferences (theme/settings toggles) live on-device in
  `shared_preferences` — content is never seeded locally.

## Status and limitations

- The web build is live (link above) and the app has been verified
  end to end on web: sign-up, email verification, password reset,
  Google sign-in, and Cloudinary image upload.
- Apple sign-in needs a paid Apple Developer account before it can
  complete; the button and code path are already in place.
- A Play Store release needs a Google Play developer account and a
  release keystore, which intentionally does not live in this repo.
