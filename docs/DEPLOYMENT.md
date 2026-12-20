# Talaash — Deployment Guide

**Live web build:** https://aliraza0908.github.io/App_Project/
**Firebase project:** `talaash-79c42`
**Repository:** App_Project (Flutter, Android + Web)

## 1. Prerequisites

- Flutter SDK with Dart `>=3.11.0 <4.0.0` (see `pubspec.yaml`).
  Dependencies are pinned (`xml`, `petitparser`) so the project runs on
  the group's current Flutter without a forced upgrade.
- Android Studio with an emulator or a physical Android device.
- Firebase CLI (`npm install -g firebase-tools`) for rules/functions
  deploys, signed in as the project owner.
- Access to the Firebase Console for project `talaash-79c42`.

Firebase client configuration is already committed:
`lib/firebase_options.dart`, `android/app/google-services.json`, and
`firebase.json` (points at `firestore.rules` and `storage.rules`).

## 2. Run locally

```powershell
flutter pub get
flutter analyze
flutter test        # 58 tests
flutter run         # Android device/emulator
flutter run -d chrome   # Web
```

## 3. Web deployment (Vercel)

The production web build is hosted on Vercel at
https://aliraza0908.github.io/App_Project/.

```powershell
flutter build web --release
```

Deploy the contents of `build/web/` to the Vercel project
(`talaash-app-amber`). After deploying:

1. Confirm the domain is listed in Firebase Console →
   Authentication → Settings → **Authorized domains** (required for
   Google/GitHub sign-in popups and auth email continue URLs).
2. Smoke-test: sign up (student `.edu.pk` rule), verify email, sign in
   with Google, create a gig, open it from a second account.

## 4. Firestore rules

`firestore.rules` (repo root) is the security boundary: signed-in reads
for public listings, owner-only writes, participant-only chats,
admin-only moderation/payment verification, server-side validation for
gigs/projects/posts, and the admin allowlist check. **Whenever the rules
change, deploy them** — otherwise new collections return
`permission-denied`:

```powershell
firebase deploy --only firestore:rules
```

or paste the file into Firebase Console → Firestore Database → Rules
and publish. Deploy `storage.rules` the same way
(`firebase deploy --only storage`) if it changes.

Collections used: `users`, `gigs`, `projects`, `posts`, `applications`
(+ `milestones`), `chats` (+ `messages`), `reviews`, `reports`,
`endorsements`, `follows`, `premiumSubscriptions`, `config`, and
per-user subcollections (`notifications`, `portfolio`, `saved`,
`relations`).

## 5. Admin allowlist setup

Admin is never self-selected in the app. Grant it in Firebase Console:

1. Firestore Database → create/open collection **`config`** → document
   **`admins`**.
2. Set field **`emails`** to an array of admin email addresses, e.g.
   `["admin@example.com"]`. Matching is case-insensitive.
3. The listed users get the admin portal on next sign-in; the same
   allowlist is enforced inside `firestore.rules`, so it cannot be
   bypassed from the client.
4. Alternative/legacy path: set `users/{uid}.role = 'admin'` on a user
   document. The allowlist document is the preferred method because it
   can be granted before the person first signs in.

Keep the allowlist short. Anyone on it can verify payments, activate
Premium and moderate all content.

## 6. Authentication providers

Firebase Console → Authentication → Sign-in method:

- **Email/Password:** enabled (with email verification).
- **Google:** enabled; works on web and Android.
- **GitHub:** enable the provider and register the OAuth app; the app
  code path is complete and tested.
- **Apple:** code complete; completing sign-in needs an Apple Developer
  account ($99/year) plus the Apple provider enabled here. Until then
  the button shows a graceful "not enabled" message.

## 7. Auth email sender (own domain)

By default, verification/reset emails come from Firebase's
`noreply@talaash-79c42.firebaseapp.com`. To send from the project's own
address (`alii@microx.tech`, sender name "Talaash") via custom SMTP,
follow [EMAIL_SENDER_SETUP.md](EMAIL_SENDER_SETUP.md). This is a Console
setting only — no app update. The sender name "Talaash" is already set
on the templates; custom SMTP/domain verification is the remaining
step, and the SMTP password is entered only in the Console, never in
code or chat.

## 8. Media uploads (Cloudinary)

Images upload to Cloudinary with an unsigned preset, configured in
`lib/core/config/cloudinary_config.dart` (`cloudName`, `uploadPreset`).
No server is involved. If the values are ever reset to `PENDING`, the
app detects the unconfigured state and uploads fail cleanly with a
message instead of saving broken links.

## 9. Push notifications (pending Blaze)

The FCM client (token registration, foreground display, tap routing,
`web/firebase-messaging-sw.js`) and the sender in `functions/index.js`
(triggered by notification documents) are complete. Deploying Cloud
Functions requires the **Firebase Blaze plan**:

```powershell
firebase deploy --only functions
```

Until then, in-app notifications work normally and pushes simply do
not send. No code change is needed when Blaze is enabled.

## 10. Payments configuration

- **Live path — manual escrow:** JazzCash/Easypaisa account details
  shown to payers live in the payments feature configuration; payers
  submit a TID, admins verify in the Payment Verification queue.
- **Future path — automated gateway:** `MerchantWalletGateway` is
  implemented behind a backend URL
  (`--dart-define=JAZZCASH_BACKEND_URL=...`). Activation needs a
  JazzCash/Easypaisa **merchant account** (only the account owner can
  open it) and a backend holding the merchant secret. Card payments
  (Stripe) are likewise a future, disabled option until a backend
  exists.

## 11. Android release (pending Play account)

```powershell
flutter build appbundle --release
```

Publishing needs a Google Play developer account ($25) and a release
keystore, which intentionally does not live in this repository. The app
runs on Android devices/emulators today via `flutter run`.

## 12. Live links

| Resource | URL |
|---|---|
| Web app (production) | https://aliraza0908.github.io/App_Project/ |
| Firebase project | `talaash-79c42` (Firebase Console) |
| Privacy policy | `PRIVACY_POLICY.md` in this repository |
| User manual | `docs/USER_MANUAL.md` |
| SRS | `docs/SRS.md` |
