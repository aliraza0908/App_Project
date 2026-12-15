# Talaash · Student Talent Marketplace (Flutter + Firebase)

Talaash students ko clients se connect karta hai: students gigs aur
portfolio showcase kartay hain, clients projects post kartay hain,
applications, chat aur notifications — sab **real data** par.
Koi demo/seed content nahi: naya account khali lists aur empty states
se start hota hai, data Firestore se aata hai.

- **52 screens**, teen journeys: Student, Client, Admin.
- **Firebase Auth** (email/password + verification + password reset, Google sign-in, Apple sign-in code — Apple needs an Apple Developer account and the Apple provider enabled in Firebase Console before it can complete; Google needs the Google provider enabled in Firebase Console). First-time social users choose Student/Client before their profile is created; admin is never self-selected.
  aur **Cloud Firestore** (real-time streams).
- Architecture: **MVVM + Clean Architecture**, feature-first.
  Detail: [ARCHITECTURE.md](ARCHITECTURE.md).

## Setup

Requirements: Flutter SDK (Dart `>=3.11.0 <4.0.0`, dekho `pubspec.yaml`)
aur Android Studio / emulator ya physical device.

```powershell
flutter pub get
flutter analyze
flutter test
flutter run
```

Firebase config pehle se repo mein hai:

- `lib/firebase_options.dart` — client config (project `talaash-79c42`)
- `android/app/google-services.json`
- `firebase.json` — Firestore rules file ki taraf point karta hai

### Firestore rules deploy karna (zaroori)

`firestore.rules` repo root mein hai. Jab bhi rules badlein, deploy karein,
warna nayi collections `permission-denied` dengi:

```powershell
firebase deploy --only firestore:rules
```

ya Firebase Console → Firestore Database → Rules mein file ka content
paste karke Publish karein.

### Pehla run

1. App kholein → role choose karein (Student/Client) → Sign up.
2. Verification email aayegi; link click karke wapas aayein, "I have
   verified my email" dabayein.
3. Feed/gigs/projects khali nazar aayenge — ye sahi hai. Pehla post,
   gig (My Gigs → Create new gig) ya project bana kar dekhein; doosra
   account bana kar wohi data doosri taraf nazar aayega.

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

Poori explanation, data-flow diagram aur presentation talking points:
[ARCHITECTURE.md](ARCHITECTURE.md).

## Data aur security

- Collections: `users`, `gigs`, `projects`, `posts`, `applications`,
  `chats` (+ `messages`), `reports`, aur per-user subcollections
  (`gigs`, `notifications`, `portfolio`, `saved`, `relations`).
  Schema table ARCHITECTURE.md Section 5 mein hai.
- `firestore.rules`: signed-in read for public listings, owner-only
  writes, participant-only chats, server-side gig/project/post validation.
- Sirf UI preferences (theme/settings toggles) device par
  `shared_preferences` mein rehti hain — content kabhi local seed nahi hota.

## Honest status / limitations

- Ye build jis environment mein tayyar hua wahan **Flutter SDK available
  nahi tha**; verification code review + import-resolution/brace checks
  se hui. Pehli dafa apni machine par `flutter analyze`, `flutter test`
  aur device run lazmi karein — koi error aaye to wohi asal report hai.
- Photo/video selection real hai lekin sirf **file name** save hota hai;
  video upload abhi nahi; images Cloudinary (unsigned preset) par upload hoti hain — cloud name + preset `lib/core/config/cloudinary_config.dart` mein fill karna hai.
- Escrow funding is manual via JazzCash/Easypaisa (0333-6868936,
  account title: Muhammad Ali Raza): the payer submits the Transaction
  ID (TID) and an optional screenshot, the payment goes to
  `pending_verification`, and an admin verifies it to `funded` (or
  rejects it back to `pending` with a note). Card payments (Stripe)
  are a future, disabled option until a backend exists. Admin role is
  assigned manually in Firebase Console (`users/{uid}.role = 'admin'`).
- Talent matching **rule-based aur explainable** hai, AI model nahi.
- Admin role abhi sign-up par choose ho sakta hai; public launch se pehle
  admin assignment sirf Firebase Console se hona chahiye.
- Play Store release ke liye Google Play developer account aur release
  keystore chahiye (repo mein nahi hai, hona bhi nahi chahiye).
