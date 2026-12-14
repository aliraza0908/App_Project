# Lab Assignment 4 — Firestore CRUD (My Gigs module)

Module: **My Gigs** (a student's services). Every gig belongs to the logged-in user.

## Task 1 — Data design

Path: `users/{uid}/gigs/{gigId}`

| Field | Type | Rule / purpose |
|---|---|---|
| title | String | Required, 5–60 chars, unique per user |
| titleLower | String | Lower-case title, used for the duplicate check |
| category | String (enum) | Development, Design, AI & Data, Writing, Marketing |
| price | Number (int) | PKR 500 – 500,000, digits only |
| deliveryDays | Number (int) | 1 – 60 |
| description | String | Required, 20–500 chars |
| contactEmail | String | Valid email format |
| isActive | Boolean | Active / Paused |
| createdAt | Timestamp | `FieldValue.serverTimestamp()` on create |
| updatedAt | Timestamp | Server timestamp on create and every update |

## Files

| File | Role |
|---|---|
| `lib/models/gig.dart` | Model class with `toMap()` / `fromMap()` |
| `lib/data/gig_repository.dart` | All Firestore calls + friendly error messages |
| `lib/core/validators.dart` | Validation rules shared by Create and Edit |
| `lib/screens/student/my_gigs.dart` | Read (StreamBuilder), search, filters, delete |
| `lib/screens/student/gig_form.dart` | Shared Create/Edit form |
| `lib/screens/student/create_gig.dart` | Create screen |
| `lib/screens/student/edit_gig.dart` | Edit screen (gig passed as route argument) |
| `firestore.rules` | Security rules |

## One-time setup

1. Firebase Console → Build → **Firestore Database** → Create database.
2. Firestore → **Rules** tab → paste `firestore.rules` → Publish
   (or run `firebase deploy --only firestore:rules`).
3. `flutter pub get` then `flutter run` on the emulator.
4. Sign in with a real Firebase account (Lab 3), open the drawer → **My Gigs**.

## Screenshot checklist for the report

- Create: empty form submitted (all "required" messages), short title, title > 60, letters blocked in price, price < 500, days > 60, short description, bad email, duplicate title, loading button, success message.
- Read: loading spinner, empty state, list newest first, search result, category filter, status filter.
- Update: prefilled form, changed list item with new "Updated" date.
- Delete: confirmation dialog, swipe-to-delete, "Gig deleted" message.
- Errors: airplane mode → "No internet connection…".
- Firebase Console: `users/{uid}/gigs` collection, one document, Rules tab.
