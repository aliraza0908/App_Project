> **⚠️ HISTORICAL RECORD — MID-LAB ASSESSMENT ONLY.**
> This file documents readiness for the **mid-lab (frontend) assessment**
> at the time it was written (52 screens, frontend route). It is **not**
> the final submission record and does not describe the current system
> (58 screens, full Firebase backend, manual escrow, endorsements,
> Premium). For the final submission see `docs/PROJECT_REPORT.md`,
> `docs/SRS.md`, `docs/TESTING_REPORT.md` and `SCREEN_INVENTORY.md`.
> Kept unchanged below for the assessment trail.

# Talaash Mid Lab — Readiness against the teacher's instructions

**Chosen route:** Option 1 (100% planned Frontend). Option 2 is not claimed.

| Teacher instruction | Implemented or required evidence |
|---|---|
| All approved frontend screens | 52 named routes (`SCREEN_INVENTORY.md`), each with its own Dart screen class; inspect functionality, not filenames only |
| Connected navigation | Named `Navigator` routes in `lib/core/router.dart`; Android back behavior must be demonstrated |
| User interactions | Feed, individual likes/comments/saves, post/gig/project creation + editing, talent filters, applications, shortlists, settings, messaging and moderation demo |
| Input validation | Email format, password length and confirmation, fixed demo verification code, nonempty post, semester range, positive budget, minimum descriptions |
| Visible states | Empty messages, list changes, app notifications, filter counts, toggles, errors and toast confirmations |
| Functional media UI | `image_picker` gallery photo and video selection with preview or file-info state; verify on Pixel 4 |
| Android demonstration | Pixel 4 emulator/phone **required**. Chrome/Web is NOT a valid examiner demo |
| Shared GitHub | ONE group repository with actual work by every member, pushes and legitimate pull requests |
| Live coding / viva | Every student understands all modules. Disable AI assistants and all non-permitted autocomplete during assessment |

### Physical emulator acceptance gate

Check each of the following **on a real Android emulator or phone** before marking an item complete:

- [ ] `flutter pub get` successful
- [ ] `flutter analyze` has no errors
- [ ] `flutter test` passes
- [ ] Pixel 4 boots and `flutter run -d <id>` launches Talaash, not Flutter Counter Demo
- [ ] All 52 screens navigable from the screen directory
- [ ] Android system back returns from details to previous screen
- [ ] Image gallery picker selects a photo and preview appears in composer/feed
- [ ] Video gallery picker selects a video and the file-information card appears
- [ ] Internet connected: remote photos render; offline: bundled fallback images render
- [ ] Manual workflow checklist passes for Student, Client and Admin
- [ ] Genuine commits from every student visible in the shared GitHub repository
- [ ] Every team member is able to explain and rewrite core UI code without AI

**Important:** All checkboxes are deliberately **unchecked** because a Pixel 4 emulator was unavailable during packaging. Don't misrepresent untested features as tested.
