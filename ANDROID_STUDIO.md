# Running Talaash in Android Studio (evaluation guide)

This project is a Flutter app. Android Studio opens it as a Flutter project —
open the **repository root folder** (the folder containing `pubspec.yaml`),
not the `android/` subfolder alone.

## Requirements

- **Flutter SDK 3.50 or newer** (Dart 3.11+). Check with `flutter --version`.
  If your Flutter is older, run `flutter upgrade` first — the project uses
  current Firebase packages and will not resolve on an old SDK.
- **Android Studio** (latest stable) with the **Flutter** and **Dart** plugins:
  Settings → Plugins → search "Flutter" → Install (Dart comes with it).
- **Android SDK Platform 37** and Build-Tools: Android Studio will offer to
  install them during the first Gradle sync — accept. Or install manually via
  SDK Manager → SDK Platforms → the API 37 platform this project compiles
  against (`compileSdk = 37`).
- **JDK 17** — bundled with Android Studio (Settings → Build Tools → Gradle →
  Gradle JDK: use the embedded JDK). Do not point it at an old JDK 8/11.
- An Android emulator (API 34+) or a physical phone with USB debugging on.
- Internet on first run (Gradle and pub packages download once).

## Steps

1. Clone or download the repository:
   `git clone https://github.com/aliraza0908/App_Project.git`
2. Android Studio → **Open** → select the cloned folder (root, with
   `pubspec.yaml`).
3. If asked, **Trust Project** and let Gradle sync finish. First sync
   downloads Gradle 9.3.1 and dependencies — give it a few minutes.
4. In the terminal (Android Studio's built-in terminal is fine) run:
   ```
   flutter pub get
   ```
5. Start an emulator (Device Manager → create/run a Pixel device) or connect
   a phone and accept the USB-debugging prompt on the phone.
6. Select the device in the top toolbar and press **Run ▶** (or
   `flutter run` in the terminal).

The app starts at the splash/welcome screen. Sign up with email (a
verification email is sent), or use Continue with Google. Student and Client
roles are selectable at sign-up; admin is assigned only from the Firebase
Console, by design.

## What is already configured (nothing to set up)

- Firebase project `talaash-79c42` — `android/app/google-services.json` and
  `lib/firebase_options.dart` are committed and point at package
  `com.microx.talaash`. Auth, Firestore and messaging work out of the box.
- Image uploads go to Cloudinary (unsigned preset) — no key needed locally.
- Release signing: `android/key.properties` is intentionally not committed.
  Debug runs need no keystore. For a release build, copy
  `android/key.properties.example` to `android/key.properties` and fill in
  your upload key; without it, release builds fall back to debug signing
  (local testing only).

## Verify before evaluation

```
flutter analyze   # no errors (info-level deprecation notes only)
flutter test      # 31 tests, all passing
flutter build apk --debug
```

## Troubleshooting

- **"flutter.sdk not set in local.properties"** — you opened the `android/`
  folder instead of the root, or Flutter plugin is missing. Open the root
  folder and run `flutter pub get` once; it regenerates `local.properties`.
- **Gradle sync fails on compileSdk 37 / platform not found** — install
  Android SDK Platform 37 via SDK Manager, then sync again.
- **Dart SDK version error on `pub get`** — your Flutter is too old;
  `flutter upgrade`, then `flutter pub get` again.
- **Google sign-in fails on Android** — email/password sign-in always works.
  Google sign-in on Android additionally needs the app's SHA-1 fingerprint
  registered in Firebase Console and a fresh `google-services.json`; the web
  build's Google sign-in already works. This is a known pending step, not a
  build failure.
- **Apple sign-in** shows a graceful message on Android — real Apple login
  needs an Apple Developer account; the button and code path are in place.
- **First build is slow** — normal; Gradle, Kotlin and Firebase download and
  compile once. Later runs are fast.
