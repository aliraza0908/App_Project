# 58-screen inventory (assessor / group reference)

Verified against `lib/core/router.dart` (December 2026). Every route
should be tapped on Android, not just counted in the repository.
Routes marked **New** were added in the product-level round after the
original 52-screen inventory.

| # | Screen | Role | Route | Note |
|---:|---|---|---|---|
| 1 | Splash | Auth | `/splash` |  |
| 2 | Welcome | Auth | `/welcome` |  |
| 3 | Role Selection | Auth | `/role_selection` |  |
| 4 | Sign In | Auth | `/sign_in` |  |
| 5 | Sign Up | Auth | `/sign_up` |  |
| 6 | Email Verification | Auth | `/email_verification` |  |
| 7 | Forgot Password | Auth | `/forgot_password` |  |
| 8 | Onboarding | Auth | `/onboarding` |  |
| 9 | Student Home | Student | `/student_home` |  |
| 10 | Explore Feed | Student | `/explore_feed` |  |
| 11 | Create Post | Student | `/create_post` |  |
| 12 | Post Details | Student | `/post_details` |  |
| 13 | Discover Gigs | Student | `/discover_gigs` |  |
| 14 | Gig Details | Student | `/gig_details` |  |
| 15 | Apply To Gig | Student | `/apply_to_gig` |  |
| 16 | My Applications | Student | `/my_applications` |  |
| 17 | My Gigs | Student | `/my_gigs` |  |
| 18 | Create Gig | Student | `/create_gig` |  |
| 19 | Edit Gig | Student | `/edit_gig` |  |
| 20 | Portfolio | Student | `/portfolio` |  |
| 21 | Add Portfolio Project | Student | `/add_portfolio_project` |  |
| 22 | My Profile | Student | `/my_profile` |  |
| 23 | Edit Profile | Student | `/edit_profile` |  |
| 24 | Connections | Student | `/connections` |  |
| 25 | People Discovery | Student | `/people_discovery` |  |
| 26 | Messages | Student | `/messages` |  |
| 27 | Chat Conversation | Student | `/chat_conversation` |  |
| 28 | Notifications | Student | `/notifications` |  |
| 29 | Saved Items | Student | `/saved_items` |  |
| 30 | Settings | Student | `/settings` |  |
| 31 | Client Home | Client | `/client_home` |  |
| 32 | Post Project | Client | `/post_project` |  |
| 33 | Project Details | Client | `/project_details` |  |
| 34 | My Projects | Client | `/my_projects` |  |
| 35 | Edit Project | Client | `/edit_project` |  |
| 36 | Talent Search | Client | `/talent_search` |  |
| 37 | Talent Filters | Client | `/talent_filters` |  |
| 38 | Talent Profile | Client | `/talent_profile` |  |
| 39 | AI Recommendations | Client | `/ai_recommendations` |  |
| 40 | Shortlisted Talent | Client | `/shortlisted_talent` |  |
| 41 | Applications Received | Client | `/applications_received` |  |
| 42 | Client Messages | Client | `/client_messages` |  |
| 43 | Client Profile | Client | `/client_profile` |  |
| 44 | Hiring Workspace | Client | `/hiring_workspace` |  |
| 45 | Payments Overview | Client | `/payments_overview` |  |
| 46 | Fund Escrow | Client | `/manual_payment` | **New** |
| 47 | Admin Dashboard | Admin | `/admin_dashboard` |  |
| 48 | Users Management | Admin | `/users_management` |  |
| 49 | User Details | Admin | `/user_details` |  |
| 50 | Posts Moderation | Admin | `/posts_moderation` |  |
| 51 | Projects Moderation | Admin | `/projects_moderation` |  |
| 52 | Reports Center | Admin | `/reports_center` |  |
| 53 | Platform Settings | Admin | `/platform_settings` |  |
| 54 | Payment Verification | Admin | `/payment_verification` | **New** |
| 55 | Skill Endorsements | Student | `/endorsements` | **New** |
| 56 | Talaash Premium | Student | `/premium_plans` | **New** |
| 57 | Gig Analytics | Student | `/gig_analytics` | **New** |
| 58 | Endorsements & Premium | Admin | `/admin_product_queue` | **New** |

Total: **58 routes** — Auth 8, Student 25, Client 16, Admin 9.
Route uniqueness and count are covered by `test/app_routes_test.dart`.
