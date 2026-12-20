# Talaash — Testing Report

**Date:** December 2026
**Build under test:** Flutter app (Android + Web), Firebase project
`talaash-79c42`, live web build https://aliraza0908.github.io/App_Project/

## 1. Automated tests

The suite contains **89 automated tests in 15 files**, all passing
(`flutter test`, verified 20 December 2026). Tests target the rules that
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
| **Total** | **89** | **89/89 passing** |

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
those numbers are **not** claimed.

**Scalability (managed backend):** Firestore and Firebase Auth scale
horizontally under Google; the practical limits are quotas, not our
code — Spark (free) tier: 50K document reads/day, 20K writes/day,
20K deletes/day, 1 GiB stored, 10 GiB/month egress; Auth free tier
covers email/password and social sign-in at FYP scale. Exceeding these
needs the Blaze plan, not a rewrite. Known hotspots in our code:
per-screen real-time listeners and client-side ranking over streamed
collections, acceptable at campus scale, to be paginated/server-ranked
before public launch.

**Stress / spike / endurance / scalability method:** `tools/loadtest.js`
is a ready k6 script with load (20 VUs), stress (100 VUs), spike
(200 VUs), recovery and endurance stages plus pass/fail thresholds
(error rate < 1%, p95 < 2 s). Run it against our own deployment with
`k6 run tools/loadtest.js`. Login/post/message/AI-request load belongs
against a self-owned backend; the on-device AI helpers add no server
load at all.
