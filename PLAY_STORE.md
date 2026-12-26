# Talaash — Google Play Store Launch Checklist

App: **Talaash** · Package: `com.microx.talaash` · Version: `1.0.0+1`
Category suggestion: Education (or Business) · Contains ads: No · In-app purchases: No

## Done in code ✅
- [x] No demo login / demo data / assessment wording in the app
- [x] Email/password sign-up, sign-in, email verification, password reset
- [x] Google + Apple sign-in buttons/flow (enable providers in Firebase Console; Apple also needs Apple Developer account $99/year)
- [x] Session persistence + auth gate (signed-in users go straight home)
- [x] Admin role is NOT self-selectable (student/client only; admin is set
      manually in Firebase Console → Firestore → `users/{uid}` → role)
- [x] In-app account deletion (Settings → Delete account, password confirm)
      — Play requires this for apps with accounts
- [x] App label "Talaash", launcher icon + adaptive icon, splash screen
- [x] Release signing reads `android/key.properties` (gitignored,
      template: `android/key.properties.example`), R8 minify + shrink on
- [x] Minimal permissions (INTERNET only; photo picker needs no permission)
- [x] SDK levels follow current Flutter stable (Play target API compliant)

## Ali ke kaam (blockers) ⚠️
1. ~~Firebase Android app re-register~~ — DONE 14 Dec 2026: new Android app
   `com.microx.talaash` registered in Firebase project `talaash-79c42`;
   `android/app/google-services.json`, `lib/firebase_options.dart` and
   `firebase.json` all point at the new app ID.
2. ~~Deploy Firestore rules~~ — DONE 14 Dec 2026: rules published in the
   Firebase Console. (Storage rules still pending: Cloud Storage needs the
   Blaze plan, decision pending.)
3. **Google Play developer account** — $25 one-time, play.google.com/console.
   Note: new personal accounts must run a closed test with 12+ testers for
   14 days before production access.
4. **Upload keystore** — generate (command in `android/key.properties.example`),
   fill `android/key.properties`, back up the `.jks` + passwords safely.
   Losing it means you can never update the app.
5. **Privacy policy URL** — host `PRIVACY_POLICY.md` content on a public page
   (e.g. microx.tech/talaash-privacy) and paste the URL in Play Console.
   Play also asks for an account-deletion web link or instructions — point
   it to the same page (it explains in-app deletion).
6. **Build the bundle**: `flutter build appbundle --release`
   → `build/app/outputs/bundle/release/app-release.aab`, upload to Play Console.
7. **Screenshots** — at least 2 phone screenshots (login, home, gigs).
   Feature graphic 1024×500. Icon 512×512 is ready (preview folder).
8. **Data safety form** — answers below.
9. **Content rating** questionnaire — social/UGC app: users can post and
   message; answer honestly (likely Teen). Declare user-generated content
   and in-app reporting (reports feature exists).

## Store listing draft
**Title:** Talaash — Student Talent Marketplace
**Short description (80 chars):**
Students showcase skills, find gigs and projects, and connect with clients.

**Full description:**
Talaash is a student-first talent marketplace. Students create a profile,
publish gigs for their skills, build a portfolio, and apply to real
projects. Clients post projects, discover emerging talent, shortlist
candidates, and message them directly.

Features:
• Student and client accounts with email verification
• Publish gigs and projects with budgets in PKR
• Community feed — share updates and discover people
• Applications with status tracking (Pending → Accepted)
• Direct messaging between students and clients
• Portfolio, saved items, notifications and search
• Report unsafe content; delete your account anytime in Settings

Built by Micro X, Sahiwal, Pakistan.

## Data safety answers (based on actual Firebase usage)
Data collected, linked to the user, not shared with third parties,
encrypted in transit (Firebase HTTPS):
- Personal info: name, email address (account) — App functionality
- User content: posts, gigs, projects, applications, messages, portfolio
  — App functionality
- App activity: saved items, likes, connections — App functionality
- No location, no contacts, no photos uploaded (media files are not
  uploaded yet — only the file name is saved with a post)
- No ads, no analytics SDKs, no data sold
- Account deletion: in-app (Settings → Delete account)

## Honest limitations (before public launch)
- Media upload (Firebase Storage) not enabled — photo/video posts save
  the file name only; the UI says so.
- Escrow funding is manual via JazzCash/Easypaisa (0333-6868936,
  account title: Muhammad Ali Raza): the payer submits the Transaction
  ID (TID) and an optional screenshot, then an admin verifies the
  payment before the escrow is funded. Card payments (Stripe) are a
  future, disabled option; real card charges will need a Stripe
  account + backend (secret key never in the app).
- Push client is wired (FCM token, foreground, tap routing);
  sending needs Cloud Functions (Blaze) or a backend sender.

## Firebase deploy commands (Ali's Firebase login needed)

```bash
firebase login
firebase deploy --only firestore:rules,storage
```

- Storage bucket already in firebase_options
  (`talaash-79c42.firebasestorage.app`); if Storage is not enabled yet,
  enable it once in Firebase Console -> Storage -> Get started, then
  deploy `storage.rules`.
- Push sending: enable Cloud Functions (Blaze plan) and add a function
  triggered on `users/{uid}/notifications/{id}` create that sends FCM
  to `users/{uid}.fcmTokens` with `data.route`. Web push also needs a
  VAPID key (Console -> Cloud Messaging -> Web Push certificates),
  passed as `--dart-define=FCM_VAPID_KEY=...`.
- Admin verification: assign `users/{uid}.role = 'admin'` manually in
  Firebase Console, deploy `firestore.rules` + `storage.rules`, then
  verify submitted payments in Admin -> Payment verification.
- Card payments (future): Stripe account (test mode first) + a small backend
  holding the secret key, then build with
  `--dart-define=STRIPE_BACKEND_URL=https://... --dart-define=STRIPE_PUBLISHABLE_KEY=pk_test_...`.
