# Pixel 4 manual acceptance walkthrough

Do not use Chrome as the final demonstration. First run `flutter analyze` and `flutter test`.

## A. Authentication (8 screens)

1. App opens branded **Splash** not counter demo. Tap Get started.
2. **Welcome** explains platform, opens **Role Selection**.
3. Select **Student**. **Sign In** rejects malformed email and passwords shorter than eight characters.
4. Open **Sign Up**. Confirm mismatched passwords show an error.
5. **Email Verification** rejects the wrong code, accepts `123456` (demo).
6. **Forgot Password** validates email, shows visible demo confirmation.
7. **Onboarding** takes you to correct role dashboard.

## B. Student experience (22 screens)

8. **Student Home** shows purple hero, images and an initial feed.
9. **Explore Feed** shows posts. Like only one; check a different post's count does not change.
10. **Create Post**: type text, select an **actual photo** from Android gallery, preview it and publish.
11. Repeat with an **actual video**: selected file name/card must appear; publish.
12. **Post Details**: add comment, see count update.
13. **Discover Gigs**: filter a category and open **Gig Details**.
14. **Apply To Gig**: submit a proposal; check **My Applications**.
15. **Create Gig** with valid title/price/description; inspect **My Gigs**.
16. **Edit Gig**: verify fields prefill, change price, no duplicate gets created.
17. **Portfolio**: add portfolio project with description; delete it.
18. **My Profile** shows stats; **Edit Profile** changes name/skills and semester validation works.
19. **People Discovery**: search, connect/disconnect; **Connections** shows updates.
20. **Messages** opens **Chat Conversation**; sender bubbles align according to author.
21. **Notifications**: mark items read.
22. **Saved Items**: saved posts, gigs, projects appear and can be revisited.
23. **Settings**: switches respond; saved-only feed applies; sign out works.
24. Bottom **Projects** displays open projects, allows student to apply.

## C. Client experience (15 screens)

25. Switch role to Client and sign in with demo credentials.
26. **Client Home** displays relevant project and hiring links.
27. **Post Project** validates amount/description, then opens **My Projects**.
28. **Project Details** shows brief; **Edit Project** prefilled edits do not duplicate.
29. **Talent Search**: query skills; **Talent Filters**: budget/semester constraints change results.
30. **Talent Profile**: shortlist and connect controls update.
31. **Smart Recommendations**: choose a project and see explainable match scores (local rule engine, NOT remote AI).
32. **Shortlisted Talent** shows the saved students.
33. **Applications Received**: accept/shortlist/reject; **Hiring Workspace** status updates.
34. **Client Messages** opens chat; **Client Profile** shows client information.
35. **Payments Overview** shows planned budgets, not real transactions.

## D. Admin experience (7 screens)

36. Switch role to Admin demo; open **Admin Dashboard**.
37. **Users Management** lists students; **User Details** restricts/restores a user.
38. **Posts Moderation** removes a demo post.
39. **Projects Moderation** changes statuses.
40. **Reports Center** resolves/reopens a report.
41. **Platform Settings** toggles update.

## E. Required platform tests

42. App gallery picker works on the real Pixel 4 environment (Android SDK 24+).
43. With wifi on, remote photos load; with wifi off, local image assets still render.
44. Android physical back returns from details, edits, and chat to previous page.
45. Rotate emulator / use small display to check layout overflow.
46. Close/reopen the app and confirm non-media demo state remains saved.
47. Tap hamburger menu and visit all **52** registered screens.
48. Each team member clones shared GitHub repo and runs the same app locally.

## Viva practice

Independently explain `main.dart`, `router.dart`, `store.dart`, `editors.dart`, `media.dart`, `matching.dart` and one screen from every module. Practise adding a form field, validating it and changing a route **without AI tools during the exam**.
