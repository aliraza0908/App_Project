# Talaash — Manual Test Walkthrough (current flows)

Run against the live web build (https://aliraza0908.github.io/App_Project/)
and/or Android (`flutter run`). First run `flutter analyze` and
`flutter test` (97 automated tests). Use three real accounts: a
**student** (`.edu.pk` email), a **client** (any email), and an
**admin** (email on the `config/admins` allowlist). There is no demo
data — empty lists on a new account are correct.

Full results table: `docs/TESTING_REPORT.md`.

## A. Authentication and access (8 screens)

1. App opens on the branded **Splash** (navy/teal/gold), not a counter
   demo. Tap Get started → **Welcome** → **Role Selection**.
2. Choose **Student**, open **Sign Up**, try a Gmail address: sign-up is
   rejected with "Students must register with their university email
   (.edu.pk)". A lookalike domain is also rejected.
3. Sign up with a real `.edu.pk` email. **Email Verification** waits;
   click the link in the inbox, return, tap "I have verified my email".
4. Sign out. **Forgot Password**: enter the registered email, use the
   reset link, sign in with the new password. Repeat with an
   unregistered email — same neutral message, nothing leaks.
5. **Continue with Google** (and GitHub) as a new user: role selection
   appears (Student/Client only, never admin); choosing Student with a
   non-`.edu.pk` Google account is rejected.
6. Apple button (until the provider is enabled): calm "not enabled"
   message, no crash.
7. **Onboarding** lands on the correct role home. Non-admin accounts
   cannot reach any admin route.

## B. Student journey

8. **Student Home / Explore Feed**: real posts only; like one post and
   confirm no other post's count changes. Save and repost (original
   author attribution shows).
9. **Create Post** with a gallery photo: image uploads to Cloudinary
   and renders for the client account too. **Post Details**: comment,
   count updates.
10. **My Profile**: LinkedIn-style header, counts below, zero counts
    hidden. **Edit Profile**: change headline/skills/semester; invalid
    semester is rejected. **Portfolio → Add Portfolio Project**, then
    delete it.
11. **My Gigs → Create Gig**: set Basic/Standard/Premium packages
    (price, days, revisions, features). Equal tier prices are rejected.
    Publish; confirm it appears in **Discover Gigs**.
12. **Edit Gig**: fields prefilled; change a price; no duplicate gig.
13. **Discover Gigs / Projects**: search (synonyms work), category and
    budget filters combine, price sort orders correctly. **Gig
    Details / Project Details** open the right listing.
14. **Apply To Gig** (or to a client project): choose a package, submit
    proposal; **My Applications** shows it with the package amount.
15. **People Discovery**: search, follow/connect; **Connections**
    updates. **Saved Items** lists saved posts/gigs/projects.
16. **Skill Endorsements**: request endorsement for one skill naming a
    teacher. Confirm you cannot approve your own request.
17. **Gig Analytics**: views/applications/saves/conversion match real
    activity from the client account.
18. **Premium Plans**: choose Monthly PKR 999 or Semester PKR 2,499,
    note the payment instructions; do not expect self-activation.
19. **Notifications**: skill-match alert arrives when a matching
    project is posted. **Settings**: theme toggle works; sign out.

## C. Client journey

20. **Client Home**; **Post Project** with budget/description
    validation; **My Projects** lists it; **Edit Project** updates in
    place without duplicating.
21. **Talent Search + Talent Filters**: skill/budget/semester filters
    change results. **Talent Profile** shows seller level, endorsed
    skills, reviews. Shortlist the student; **Shortlisted Talent**
    shows them.
22. **AI Recommendations** for the project: match scores show reasons
    (skills/budget) and the cheapest student does not automatically win.
23. **Applications Received**: accept the student's application;
    **Hiring Workspace** reflects the status. **Client Messages**:
    chat both ways; propose a milestone, student accepts and completes
    it; out-of-order transitions are not possible.
24. **Payments Overview → Fund Escrow** (`/manual_payment`): account
    details shown; submit a TID (invalid format rejected); state
    becomes **Pending verification**. Confirm there is no way to mark
    your own payment funded.
25. After admin verification (Section D), escrow shows **Funded**;
    complete milestones, release, then leave a review — it appears on
    the student's profile and counts toward seller level.
26. **Client Profile** edits save correctly.

## D. Admin journey

27. Sign in with the allowlisted email → **Admin Dashboard** counts
    match live data.
28. **Payment Verification**: the client's TID submission is queued.
    Reject once with a note (client sees the note, state back to
    Pending), resubmit as client, then Verify (state Funded both sides).
29. **Endorsements & Premium** (`/admin_product_queue`): approve the
    student's endorsement (badge appears on profile); verify the
    Premium TID and activate (Premium active until expiry).
30. **Users Management → User Details**; **Posts/Projects Moderation**
    remove a test item (gone for everyone); **Reports Center** shows a
    submitted report; **Platform Settings** opens.

## E. Account lifecycle

31. **Settings → Delete account** on a throwaway account: password
    confirmation required; account and private data are removed and
    sign-in no longer works.
32. Android back button returns from detail screens to the previous
    screen throughout.

## Known limitations to state, not hide

- Push notifications do not send until the Cloud Function sender is
  deployed (Firebase Blaze plan); in-app notifications work.
- Apple sign-in completes only after the Apple Developer account and
  provider are enabled.
- Payment verification is manual (admin checks the TID); automated
  JazzCash/Easypaisa gateway needs a merchant account + backend.
