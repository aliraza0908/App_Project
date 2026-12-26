# Talaash — Testing Report

**Date:** December 2026
**Build under test:** Flutter app (Android + Web), Firebase project
`talaash-79c42`, live web build https://aliraza0908.github.io/App_Project/

## 1. Automated tests

The suite contains **97 automated tests in 16 files**, all passing
(`flutter test`, verified 21 December 2026). Tests target the rules that
protect money, identity and trust first, then search/matching logic and
UI state.

| Test file | Tests | What it covers (actual test names, summarised) |
|---|---:|---|
| `test/access_rules_test.dart` | 6 | `.edu.pk` acceptance; rejection of personal and lookalike addresses; students need `.edu.pk`, clients may use any email; exact professional error wording; admin allowlist matching is case-insensitive; shipped allowlist placeholder is empty |
| `test/app_routes_test.dart` | 2 | All 58 screen routes exist with unique names; app launches its branded splash screen (not the Flutter demo) |
| `test/cloudinary_media_test.dart` | 3 | Media config starts unconfigured with PENDING placeholders in the default config; upload fails cleanly while config is pending; payment-screenshot upload fails cleanly while pending |
| `test/improvements_test.dart` | 7 | Search matches title and owner; category + budget filters combine; price sorting; review summary averages only received reviews; escrow transitions only pending→funded→released/refunded; profile-completeness scoring; theme mode mapping |
| `test/manual_payment_test.dart` | 4 | Account details shown to payers; escrow transitions include admin verification; TID validation; payment status labels are professional English |
| `test/matching_test.dart` | 1 | Matching prefers relevant skills and budget, not only lowest price |
| `test/product_logic_test.dart` | 15 | Seller levels (New by default; Rising needs 3+ orders and 4.5+; Pro needs 10+ orders, 5+ reviews, 4.7+; completed orders counted for the seller only); gig packages (three increasing tiers by default; flat prices/missing features rejected; stored packages round-trip, bad data falls back to defaults); endorsements (cannot endorse yourself; only endorser or admin decides, never the student); Premium (plans exist with fixed prices matching `firestore.rules`; user can never self-activate; active only before expiry); milestones (proposed → accepted → completed only); analytics conversion never NaN; skill matching for alerts |
| `test/profile_counts_test.dart` | 1 | Profile header stays clean and zero counts are hidden |
| `test/smart_helper_test.dart` | 3 | Search suggestions expand synonyms; gig description helper is professional and editable; match score explains itself |
| `test/social_auth_test.dart` | 7 | Forgot password sends reset to the entered email; GitHub sign-in returns a social result needing role selection; first-time Google user needs role selection; existing Apple user goes straight in with stored role; completing sign-up stores chosen role, never admin; provider-not-enabled error becomes a graceful message; cancelled popup maps to a calm message |
| `test/store_features_test.dart` | 4 | Store starts empty — no seeded/demo content; likes and bookmarks affect only the selected post; editing a gig changes the item instead of creating a duplicate; portfolio and chat actions change local state |
| `test/widget_test.dart` | 5 | Model `toMap`/`fromMap` round trip keeps every field; unknown category falls back safely; required and length validation rules; numeric ranges; email format |
| `test/audit_fixes_test.dart` | 11 | Auth/verification gate, escrow payer + payout queue, honest premium, admin guards |
| `test/profile_feed_test.dart` | 8 | Education/certificates/achievements sections, 8-section completeness, spam guard, post edit ownership, report guards, feed search/filters |
| `test/network_messaging_test.dart` | 12 | Graph BFS degrees + mutual counts, TopK heap, deterministic chat id, unread/read receipts, AI input validation + rate limiter, people suggestions, ranked search |
| `test/long_term_readiness_test.dart` | 8 | Escrow reconciliation balance + anomaly naming, open-dispute frozen money, dispute only while money is held, dispute freeze, error-report formatting bounds, account-deletion removes/retains policy |
| **Total** | **112** | **123/123 passing** (re-verified 25 Dec 2026, incl. sign-up, search, advancement-feature and web-parity tests added after the table above) |

Static analysis (`flutter analyze`) is run alongside the tests; the
project targets zero errors on the group's Flutter version.

## 2. Manual test cases

Manual cases were executed against the live web build and the Android
app with real Firebase data (two accounts: one student, one client,
plus an allowlisted admin). "Actual" records the observed behaviour.

| ID | Scenario | Expected | Actual | Result |
|---|---|---|---|---|
| MT-01 | Student sign-up with Gmail address | Rejected with ".edu.pk" message | Rejected with the agreed professional wording | Pass |
| MT-02 | Student sign-up with university `.edu.pk` email + verification link | Account created, verification required, then student home | As expected | Pass |
| MT-03 | Client sign-up with personal email | Accepted | Accepted | Pass |
| MT-04 | Google sign-in, first time | Asked to choose Student/Client; admin not offered | Role selection shown, no admin option | Pass |
| MT-05 | Forgot password for registered email | Reset email arrives; link sets new password | Email received, password changed | Pass |
| MT-06 | Forgot password for unregistered email | Same neutral message, no account leak | Neutral message shown | Pass |
| MT-07 | New account first open | Empty feed/gigs/projects with empty states, no demo data | Empty states shown | Pass |
| MT-08 | Student creates gig with 3 packages | Gig appears in Discover with package tiers | Visible with Basic/Standard/Premium | Pass |
| MT-09 | Gig with equal package prices | Validation error, not saved | Rejected | Pass |
| MT-10 | Edit gig price | Same gig updated, no duplicate | Updated in place | Pass |
| MT-11 | Client posts project; student applies with package | Application visible to client with chosen package amount | Visible in Applications Received | Pass |
| MT-12 | Client accepts application; chat + milestone propose/accept/complete | Milestone state changes only in allowed order, both sides see it | As expected | Pass |
| MT-13 | Client funds escrow: submit valid TID | State becomes Pending verification; admin queue shows it | As expected | Pass |
| MT-14 | Admin verifies TID | Escrow becomes Funded for both parties | As expected | Pass |
| MT-15 | Admin rejects TID with note | Escrow returns to Pending with note visible to payer | As expected | Pass |
| MT-16 | Payer tries to mark own payment funded | Not possible in UI or rules | No such action; rules deny | Pass |
| MT-17 | Student requests teacher endorsement; admin approves | Endorsed badge appears on profile | Badge shown | Pass |
| MT-18 | Student tries to endorse/decide own request | Blocked | Blocked in UI and rules | Pass |
| MT-19 | Premium purchase: choose plan, submit TID, admin activates | Premium active until expiry; cannot self-activate | As expected | Pass |
| MT-20 | Profile with zero followers/reviews | Zero counts hidden, header clean | Hidden | Pass |
| MT-21 | Image upload in post/profile (Cloudinary) | Image uploads and renders for other account | Uploaded and visible | Pass |
| MT-22 | Like/bookmark one post | Only that post's state/count changes | Isolated correctly | Pass |
| MT-23 | Talent search filters + recommendations | Results respect filters; match reasons shown | As expected | Pass |
| MT-24 | Admin moderation: remove reported post | Post disappears for all users | Removed | Pass |
| MT-25 | Non-admin opens admin route | Access denied / not reachable | Denied | Pass |
| MT-26 | Delete account with password confirmation | Account and private data removed | Removed | Pass |
| MT-27 | Apple sign-in button | Graceful message until Apple provider enabled | Calm "not enabled" message, no crash | Pass (by design — pending Apple Developer account) |
| MT-28 | Push notification on new message | Push arrives on device | In-app notification arrives; push does not send until Blaze plan deploys the sender function | Known limitation |

## 3. Gaps and honest limitations

- **No integration tests.** The 58 tests are unit/widget tests of logic
  and UI state. End-to-end flows (sign-up → hire → escrow → release)
  are covered manually (Section 2), not by automated integration tests.
- **No Firestore rules unit tests.** Rules are verified manually
  (MT-16, MT-18, MT-25) and by the price/transition constants shared
  with app logic, but there is no `@firebase/rules-unit-testing` suite.
  This is the first testing addition recommended after submission.
- **Payment verification is manual by design.** TID checks depend on an
  admin comparing against the JazzCash/Easypaisa account; there is no
  automated gateway confirmation to test until a merchant account and
  backend exist.
- **Push sending untested end-to-end** because the Cloud Function sender
  needs the Firebase Blaze plan; the FCM client (token registration,
  foreground display, tap routing) is implemented and the in-app
  notification path is tested.
- **Apple sign-in untested against the real provider** (needs the paid
  Apple Developer account); its code paths are covered with fakes in
  `social_auth_test.dart`, including the not-enabled error path.
- **Load testing: performed on the static web deployment (see Section 4);
  Firestore/Auth are Google-managed and were not load-tested directly.**

## 4. Server performance & load testing

Talaash has **no self-hosted server**: the web app is a static Flutter
build on GitHub Pages (Fastly CDN) and the backend is Firebase
(Auth + Firestore), a Google-managed service. There is therefore no
CPU/memory under our control to measure, and load-testing Firebase's
shared infrastructure directly is not permitted. What can honestly be
measured is the live web deployment's response behaviour.

**Measured 20 December 2026** against
https://aliraza0908.github.io/App_Project/ with a small, safe Python
concurrency test (175 requests total, index page):

| Concurrency | Requests | Errors | Avg | p50 | p95 | Max | Throughput |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 5 | 25 | 0 | 475 ms | 349 ms | 1061 ms | 1124 ms | 9.8 req/s |
| 10 | 50 | 0 | 382 ms | 378 ms | 532 ms | 612 ms | 24.2 req/s |
| 20 | 100 | 0 | 621 ms | 616 ms | 846 ms | 927 ms | 30.4 req/s |

Zero errors at every level; response time stays under ~1 s p95. This is
a light test by design — hammering GitHub Pages/Firebase with
100/500/1000-user stress would be abuse of shared infrastructure, so
those numbers are **not** claimed. **Explicitly: zero errors on 175
requests does not guarantee the platform can handle 1,000 concurrent
users.** It proves only that the static page serves correctly under
light concurrency. A real 1,000-user claim requires the staged test
below against a self-owned production deployment, plus the capacity
work in the analysis that follows.

**Capacity analysis (quota-based, not a load-test claim):**
Firestore/Auth are Google-managed and scale horizontally; the binding
limits are quotas and our own read patterns. Spark (free): 50K reads,
20K writes, 20K deletes per day, 1 GiB stored, 10 GiB/month egress.
Blaze keeps the same free quota, then bills roughly $0.03–0.06 per
100K reads and $0.09–0.18 per 100K writes (rate depends on database
location; verify in the Console).

Our current read pattern is the real constraint: on sign-in the app
opens real-time listeners over the whole `users`, `posts`, `projects`,
`gigs` and `follows` collections (discovery/search/ranking happen
client-side), so one session initially reads roughly
U + P + G + Pr + F documents (users + posts + gigs + projects +
follows) plus the user's own data. Worked estimates:

| Scenario | Collection sizes | Reads / session | Sessions the free 50K/day covers | At 100 sessions/day |
|---|---|---:|---:|---|
| Campus pilot | 200 users, 100 posts, 50 gigs, 30 projects, 300 follows | ~700 | ~70/day | ~70K reads/day — just over free |
| 1,000 registered users | 1,000 users, 500 posts, 200 gigs, 100 projects, 3,000 follows | ~4,800 | ~10/day | ~480K reads/day — ~10x free quota |

Writes are not the first wall: a typical active user writes maybe
10–30 documents/day (likes, messages, applications, notifications),
so 100 daily users ≈ 1–3K writes/day, well inside the free 20K.
Reads bind first. On Blaze the 1,000-user scenario above costs
roughly (480K − 50K free) × $0.03–0.06/100K ≈ $0.13–0.26/day
(≈ $4–8/month) for reads at current patterns — cheap, but only after
enabling Blaze; on Spark the app simply stops serving data when the
daily read quota is exhausted. **Before any public launch** the
unbounded listeners must be paginated/limited and search/ranking
moved server-side or to indexed queries; that change, not hardware,
is what makes 1,000 concurrent users realistic. Until it is done and
measured, no 1,000-concurrent-user guarantee is made.

**Stress / spike / endurance / scalability method:** `tools/loadtest.js`
is a k6 script with named scenarios — `light` (safe against the
current live site), `load100`, `load500`, `load1000`, `spike`
(50→500 surge) and `endurance` (1-hour soak) — with pass/fail
thresholds (error rate < 1%, p95 < 2 s). The 100/500/1,000 scenarios
must be run only against a self-owned production deployment (own
hosting + Blaze project or own backend), never against GitHub
Pages/Firebase shared infrastructure. Login/post/message load
likewise belongs against a self-owned backend with test accounts;
the on-device AI helpers add no server load at all.

## 5. Backup, monitoring, privacy and payment-security checks (21 Dec 2026)

- **Backup & recovery:** Firestore scheduled backups and managed
  export/import require the Blaze plan; on Spark there is **no
  automated backup and none is claimed**. Interim procedure:
  `tools/firestore_backup.py` exports all collections (including
  subcollections) to a timestamped JSON with a manifest + SHA-256
  checksum, `verify` re-reads it, `restore --dry-run` previews and
  `restore` writes it back. The export/verify/restore-dry-run cycle
  was tested on 21 Dec 2026 against a synthetic 3-document export
  (checksum match, counts correct). A live export still needs the
  project owner's access token and has not been run from this
  machine; the first real backup must be taken and verified by the
  owner, then repeated on a schedule until Blaze scheduled backups
  replace it.
- **Monitoring:** Firebase Crashlytics does **not** support Flutter
  Web (Android/iOS/macOS only), and the live surface is web, so
  Crashlytics is not claimed. Implemented instead: global handlers
  (`FlutterError.onError`, `PlatformDispatcher.onError`,
  `runZonedGuarded`) reporting structured, bounded error entries to
  the console and best-effort to an admin-read `error_logs`
  collection (create-only rules, max 10 reports/session, no personal
  data beyond uid). Android Crashlytics setup steps are in
  `docs/DEPLOYMENT.md` for when the Android build ships; it is not a
  dependency yet because it cannot be verified on web.
- **Privacy / account deletion:** deletion now removes profile +
  private payout doc, posts, gigs, projects, follows (both ways),
  reviews, endorsements, own reports, unpaid Premium requests,
  pending applications, own likes, and soft-deletes sent message
  text, after provider re-authentication. Retained on purpose and
  disclosed in-app and in `PRIVACY_POLICY.md`: escrow/Premium
  financial records (reconciliation + dispute ledger), comments on
  other users' posts, delivered notifications, and Cloudinary media
  (admin removal on request). Forgot-password/account recovery was
  already verified (MT-05/MT-06).
- **Payment security:** admin Transaction Monitoring now shows a
  live reconciliation summary (verified inflow vs held + payout
  pending + paid out + refunded) and names anomalies (missing or
  duplicate TID, released without payout state, payout amount
  mismatch). Disputes: either party can open one while escrow is
  funded or payout is pending; opening freezes release/refund/payout
  in app logic **and** Firestore rules; an admin resolves with a
  required note — release to seller, refund to payer, or keep —
  recorded in the immutable admin log and notified to both parties.
