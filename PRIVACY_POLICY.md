# Talaash Privacy Policy

_Last updated: 21 December 2026 · Micro X, Sahiwal, Pakistan_

Talaash is a student talent marketplace operated by Micro X. This policy
explains what data the app collects and why.

## Data we collect
- **Account data:** your name, email address, and role (student or
  client), stored with Firebase Authentication and Cloud Firestore.
  Student accounts require a university email address (`.edu.pk`).
- **Social sign-in data:** if you sign in with Google, GitHub or Apple,
  we receive your name, email address and profile photo URL from that
  provider, and store them as your Talaash profile basics. We never
  receive or store your Google/GitHub/Apple password.
- **Profile data:** about text, skills, semester, portfolio items, and
  profile photo that you add.
- **Content you create:** posts, gigs, projects, applications,
  comments, likes, saved items, reviews, endorsement requests, and
  messages you send to other users.
- **Uploaded media:** photos and images you choose to upload (profile
  photo, post images, portfolio images, payment screenshots) are
  uploaded to **Cloudinary**, our media host, and served from there.
  Only upload images you have the right to share; payment screenshots
  should show the transaction details needed for verification and
  nothing more. **Student card images are the exception:** they are
  stored privately in Firebase Storage, readable only by you and
  platform admins verifying your student status — never served from
  a public link.
- **Payment data:** for escrow funding and Talaash Premium, we store
  the JazzCash/Easypaisa **Transaction ID (TID)** you submit, the
  amount, the order/plan it belongs to, an optional payment screenshot,
  and the admin verification result. We never ask for or store your
  JazzCash/Easypaisa PIN, bank password, or card details — payments
  are made by you inside your own wallet app.
- **Premium subscription data:** your plan (Monthly/Semester), start
  and expiry dates, and activation status.
- **Notification data:** in-app notifications, and — on devices where
  you allow notifications — a Firebase Cloud Messaging (FCM) device
  token used only to deliver Talaash notifications to that device.
- **Safety reports** you submit about content or users.

We do **not** collect your location, contacts, or device identifiers
for advertising. The app contains no ads and no third-party analytics.

## How we use it
Only to run the marketplace: showing your profile and content to
signed-in users, matching students with projects, delivering messages
and notifications, verifying payments, activating Premium, and
moderating reported content. We never sell your data.

## Sharing
Your profile, posts, gigs, and projects are visible to other signed-in
Talaash users. Messages are visible only to the conversation
participants. Payment TIDs and screenshots are visible only to you and
platform admins who verify them. Data is stored on Google Firebase
infrastructure and uploaded media on Cloudinary, encrypted in transit.

## Account deletion
You can delete your account at any time inside the app:
**Settings → Delete account**. You confirm with your password, or by
re-confirming with Google/Apple/GitHub if you signed in that way.
Deletion immediately removes: your sign-in account and profile
(including your private payout number), posts, gigs, projects,
portfolio, saved items, connections, follows, notifications, reviews
and endorsements involving you, reports you submitted, unpaid
Premium requests, pending applications with no money in escrow, your
likes on other people's posts, the text of messages you sent
(shown to the other person as "Message deleted"), and your student
card image in private storage.

Some records are kept after deletion, only for the reasons stated:
escrow records where money was funded, released or refunded, and
paid/active Premium records (amount, Transaction ID and status),
because both parties and the platform need them for payment
reconciliation and dispute history. Comments you wrote on other
people's posts, notifications already delivered to other users, and
images already uploaded to our media host (Cloudinary) are removed
by an admin on request — contact us below. If you forgot your
password, use **Forgot password** on the sign-in screen; we email a
reset link and never ask for your password directly.

## Error reports
If the app hits an unexpected error, it may store a short technical
report (error type, truncated message, where it happened, platform,
and your user id) so we can fix it. It contains no message content,
payment details or profile data, and only platform admins can read
these reports.

## Children
Talaash is intended for users aged 13 and above (students and clients).

## Contact
Questions about this policy: cto@microx.tech
