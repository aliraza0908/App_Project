# Talaash — User Manual

Talaash connects university students with clients who need freelance
services. Students publish gigs and build a verified profile; clients
post projects and hire with escrow-protected payments.

**Use it on the web:** https://aliraza0908.github.io/App_Project/
The same account works on Android and Web.

---

## 1. Getting started (everyone)

1. Open the app and tap **Get started**.
2. Choose your role:
   - **Student** — you must register with your **university email**
     (an address ending in `.edu.pk`). Personal emails such as Gmail are
     not accepted for student accounts; this is how Talaash proves you
     are a real student.
   - **Client** — any valid email address works.
3. Sign up with email and password, **or** continue with **Google** or
   **GitHub**. (Apple sign-in is built in and will appear once enabled.)
   First-time social users are asked to pick Student or Client.
4. If you signed up with email, open the verification email and tap the
   link, then return to the app and tap **"I have verified my email"**.
5. Complete the short onboarding. You land on your role's home screen.
   Lists start empty — that is normal; content appears as people post.

**Forgot your password?** On the Sign In screen tap **Forgot password**,
enter your email, and use the reset link that arrives. For security the
app always says "If an account exists for this email, a reset link has
been sent", whether or not the address is registered.

## 2. Student guide

### 2.1 Build your profile
1. Go to **My Profile → Edit Profile**.
2. Add your headline, about text, skills and semester, and a profile
   photo. A complete profile ranks better in client searches.
3. Add work samples under **Portfolio → Add Portfolio Project**.
4. Your profile shows your seller level, teacher-endorsed skills,
   followers and reviews. Counts that are still zero are hidden, so a
   new profile never looks empty.

### 2.2 Publish a gig
1. **My Gigs → Create new gig**.
2. Enter title, category and description. The description helper can
   draft professional wording from your skills — edit it before saving.
3. Set your three packages — **Basic, Standard, Premium** — each with
   price, delivery days, revisions and included features. Prices must
   increase from Basic to Premium.
4. Publish. Your gig appears in **Discover Gigs** for everyone.

### 2.3 Find work and apply
1. **Discover Gigs** to browse services, or open **Projects** to see
   client briefs. Use search, category and budget filters, and price
   sorting.
2. Open a listing, choose a package, write a short proposal, and submit.
3. Track replies and status under **My Applications**.
4. When a client accepts, continue in **Messages**: agree the work,
   propose **milestones** inside the chat, and mark them complete as you
   deliver.

### 2.4 Get paid (escrow)
1. The client funds the order first (JazzCash/Easypaisa, verified by an
   admin) — you can see the payment state on the order.
2. Deliver the agreed work and complete the milestones.
3. The client releases the escrow; the amount is paid out to you.
   If something goes wrong, the admin can refund the client instead —
   neither side can move the money alone.

### 2.5 Grow your reputation
- **Seller levels** are automatic: Rising Talent at 3+ completed orders
  with 4.5+ rating; Pro Seller at 10+ orders, 5+ reviews and 4.7+.
- **Teacher endorsements:** open **Skill Endorsements**, pick one skill
  and name your teacher. When the teacher (or an admin) approves, an
  endorsed badge appears on your profile. You cannot endorse yourself.
- **Gig Analytics** shows views, applications, saves and conversion for
  each of your gigs, so you can improve titles and packages.
- **Feed & people:** post updates in **Create Post**, follow people from
  **People Discovery**, and manage **Connections**. New gigs/projects
  matching your skills arrive as **Notifications**.

### 2.6 Talaash Premium (optional)
1. Open **Talaash Premium** and choose **Monthly (PKR 999)** or
   **Semester (PKR 2,499)**.
2. Pay the shown JazzCash/Easypaisa account and submit the
   **Transaction ID (TID)**.
3. An admin verifies the payment and activates Premium. Activation is
   never automatic and you cannot activate it yourself — this keeps the
   system honest while payments are manual.

## 3. Client guide

### 3.1 Post a project
1. **Post Project** → title, category, description and budget.
2. Publish; manage or edit it later under **My Projects**. Students
   apply with proposals and package choices.

### 3.2 Find and hire talent
1. **Talent Search** with **Talent Filters** (skills, budget, semester),
   or open **AI Recommendations** for a project to see explainable match
   scores — the app shows *why* each student matches (skills, budget),
   not just a number.
2. Open a **Talent Profile** to check seller level, teacher-endorsed
   skills, portfolio and reviews. **Shortlist** promising students.
3. Review proposals in **Applications Received**; accept, shortlist or
   reject. Accepted work moves to the **Hiring Workspace**.
4. Chat in **Client Messages** and agree **milestones** before work
   starts.

### 3.3 Pay safely with escrow
1. Open **Payments Overview → Fund Escrow** for the order.
2. Send the amount to the JazzCash/Easypaisa account shown in the app.
3. Submit the **Transaction ID (TID)** and, optionally, a screenshot of
   the payment. The order shows **Pending verification**.
4. An admin checks the TID and marks the escrow **Funded** (or rejects
   it back with a note if the TID does not match).
5. When the student delivers and milestones are complete, release the
   payment. States you may see: *Pending → Pending verification →
   Funded → Released* (or *Refunded*).
6. **If something goes wrong**, either side can tap **Raise a
   dispute** on the order while the escrow is funded or the payout
   is still pending. The money freezes — nobody can release, refund
   or pay it out — until our team reviews both sides and resolves
   it: release to the seller, refund to the payer, or keep the
   escrow as it is. You will see the resolution note on the order.

### 3.4 After delivery
Leave a review for the student. Reviews are public on their profile and
count toward their seller level, so honest reviews help the next client.

## 4. Admin guide

Admin access is granted only to emails on the platform allowlist
(managed in Firebase Console, `config/admins`). There is no admin
sign-up in the app.

1. **Admin Dashboard** — live platform counts.
2. **Payment Verification** — the escrow queue. For each submission,
   check the TID against the receiving JazzCash/Easypaisa account, then
   **Verify** (escrow becomes Funded) or **Reject** with a note (the
   payer sees the note and can resubmit).
3. **Endorsements & Premium** — approve/reject teacher endorsement
   requests, and activate Premium subscriptions after verifying their
   TID. Never activate before the money is confirmed.
4. **Users Management / User Details** — inspect and moderate accounts.
5. **Posts Moderation / Projects Moderation / Reports Center** — review
   reported content and remove violations.
6. **Transaction Monitoring** — every escrow with a reconciliation
   summary at the top: verified money accounted as held, payout
   pending, paid out and refunded. If the card says the ledger needs
   attention, read the listed anomalies (missing/duplicate TID,
   payout mismatch) before moving more money. Open disputes appear
   under the **Open disputes** filter; resolve each with release,
   refund or keep, always with a note both parties can read. For a
   refund, transfer the amount back to the payer's number and keep
   the TID.
7. **Platform Settings** — platform-level options.

## 5. Account and privacy basics

- **Settings** controls theme and notification preferences.
- **Delete account:** Settings → Delete account (password or
  provider confirmation). The dialog lists exactly what is deleted
  immediately and what payment records are kept for reconciliation
  and disputes; the same list is in `PRIVACY_POLICY.md`.
- Messages are visible only to the two participants. Profiles, gigs,
  projects and posts are visible to signed-in users. See
  `PRIVACY_POLICY.md` for the full policy.

## 6. Troubleshooting

| Problem | What to do |
|---|---|
| "Students must register with their university email (.edu.pk)" | Use your university email for a student account, or register as a Client with a personal email. |
| Verification email did not arrive | Check spam; confirm the address is correct; use "resend" on the verification screen. |
| Reset email did not arrive | The address may not be registered, or the mail is in spam. The app cannot confirm which, by design. |
| Lists are empty | Talaash shows real data only — there is no demo content. Create the first post/gig/project, or check filters. |
| Payment stuck on "Pending verification" | An admin verifies TIDs manually; make sure the TID you submitted matches your JazzCash/Easypaisa receipt exactly. |
| Image upload failed | Check your connection and retry; the app reports the failure instead of saving a broken image. |
