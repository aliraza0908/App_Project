# Talaash · Flutter Frontend (Mid Lab Assessment Edition)

**Project scope: Option 1, 100% Frontend implementation target.** No backend, database server, real account service or paid API is required to launch the UI. This is a **functional local frontend demo**, not a deployed social platform.

## What's inside

- 52 distinct screen classes under `lib/screens/{auth,student,client,admin}`.
- Dedicated Student, Client and Admin journeys; working local forms, edit/prefill, chat, feed reactions, moderation and role selection.
- 5-tab student navigation (Feed / Projects / Gigs / Network / Messages); screen directory and global search.
- Real Android photo and video gallery selection through `image_picker` (no remote upload). Photo preview and video file metadata are shown in the composer. **Selected media bytes are not permanently stored**; other local demo data is persisted using `shared_preferences`.
- Bundled original graphic assets in `assets/images/` (offline-ready) and network photo URLs with automatic fallbacks.
- Rule-based, explainable student matching UI. **This is a simulated frontend preview, not an AI API**.
- Global search for people, posts, projects and gigs. Input validation for email, password, project/gig forms, budgets and semester.
- Android-first launch helper that generates platform files safely without touching your Dart source.
- Tests for route count, startup branding, local state and explainable matching.

## Important truth about validation

**Flutter SDK and Android emulator are NOT available in the environment used to package this ZIP.** Local static checks confirmed 52 screen files, 52 unique routes, local import paths and bundled image assets. This is NOT a substitute for a successful `flutter analyze`, `flutter test` and Pixel 4 build. Until you run those commands and the complete manual checklist, do not claim the application is fully validated or guaranteed to satisfy your examiner.

## Folder you must open

Extract the ZIP once, then open **`Talaash_Frontend_Assessment_Ready`** in Android Studio. It directly contains `pubspec.yaml`, `lib/`, `assets/` and `RUN_PIXEL4.bat`. There is **NO second nested Flutter project**. Do not run commands in the outer ZIP-download directory. Do **not** run `flutter create .` in this folder yourself.

## One-click Pixel 4 Android launch (Windows)

1. Install Flutter SDK 3.47.2+ and Android Studio, including SDK/command-line tools.
2. Run `flutter doctor --android-licenses`, approve licenses if prompted.
3. Android Studio > **Tools > Device Manager** > Start your **Pixel 4** emulator and let it reach its Home screen.
4. Double-click **`RUN_PIXEL4.bat`** (or from Android Studio terminal run):

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\run_pixel4.ps1
```

The script creates Android platform support **in a temporary directory**, then copies only the Android project into the current Flutter folder. It does **not** overwrite `lib/main.dart`. It sets Android minimum SDK to 24 for `image_picker` and adds Internet permission for network pictures. Then it runs `flutter pub get`, detects the Android emulator, and calls `flutter run -d <device_id>`.

If the emulator is not found, check `flutter devices` and start it from Device Manager. Do **not** choose Chrome for your teacher's demonstration.

## Checks before submission

Run from the **same exact project root**:

```powershell
flutter analyze
flutter test
flutter devices
flutter run
```

Or run `powershell -NoProfile -ExecutionPolicy Bypass -File .\check_project.ps1` for analysis + tests. Fix **all** errors before the assessment. See `MANUAL_TEST.md` for all core workflows and `SCREEN_INVENTORY.md` for the 52-route list.

## Architecture

```text
lib/
  main.dart                # only app startup, no 52-way mega switch
  core/router.dart         # 52 registered named routes
  core/theme.dart          # premium editorial light palette
  core/editors.dart        # validated forms, media picker
  data/store.dart          # typed demo state + persistence
  data/matching.dart       # explainable local ranking
  widgets/pieces.dart      # reusable cards, navbar, content tiles
  widgets/media.dart       # network images + offline assets
  widgets/search.dart      # real global search UI
  screens/auth/            # 8 screens
  screens/student/         # 22 screens
  screens/client/          # 15 screens
  screens/admin/           # 7 screens
assets/images/             # 6 locally bundled illustration photos
```

## Local demo account flow

Splash > Welcome > Role Selection > Sign In. Sign in using a plausible **demo** email such as `student@example.com` and any password of at least 8 characters. Sign Up checks password confirmation and proceeds to a **demo verification code `123456`**. The app does not create remote accounts or send emails.

Demo data is kept using local device preferences, for educational UI verification only. **Do not enter your real password or sensitive personal information.**

## Teacher requirements

The supplied four-page *Mid Lab Assessment Instructions* defines Option 1 as a fully working planned frontend: all approved screens, navigation flows, interactions, input validation and visible states. The same instructions mandate ONE shared GitHub repository with genuine contributions from each student, and demonstration on an actual Android device or emulator; browser demos receive zero marks. All teammates must understand all code and be ready to change/rewrite components without AI tools during examination. See `ASSESSMENT_READINESS.md`.

## Known limitations of this build

- Remote server login, email delivery, real AI calls, realtime multi-user messaging and payment processing are deliberately **not** implemented for the frontend-only option.
- Photo selection has real device gallery integration; photo preview remains visible **during the app session**. Selected videos show a media-file card rather than in-app playback, and neither type uploads to a server.
- Shared preferences are a demo persistence layer, not a secure or scalable backend.
- A manual Android usability/compilation pass remains mandatory on your machine. No zero-error run guarantee is made without that test.
