# Talaash - First 8 Screens (Flutter)

AI-powered trust-based freelance and job marketplace for university students.
Ye project ke pehle 8 screens ka UI hai (abhi dummy data ke saath, backend nahi).

## Run kaise karein

1. Naya Flutter project banayein:
   ```
   flutter create talaash
   ```
2. Is zip ka `lib/` folder aur `pubspec.yaml` apne `talaash/` project mein replace kar dein.
3. `test/widget_test.dart` delete kar dein (purane `MyApp` ko dhoondta hai).
4. Terminal mein:
   ```
   flutter pub get
   flutter run
   ```

Internet chahiye (Google Fonts pehli baar download hote hain).

## Screens

| # | Screen | File |
|---|--------|------|
| 1 | Splash (radar animation) | `lib/screens/splash_screen.dart` |
| 2 | Onboarding (3 pages) | `lib/screens/onboarding_screen.dart` |
| 3 | Login (Student / Client) | `lib/screens/login_screen.dart` |
| 4 | Sign Up + email verification | `lib/screens/signup_screen.dart` |
| 5 | Home Dashboard | `lib/screens/home_screen.dart` |
| 6 | Job Detail + Apply | `lib/screens/job_detail_screen.dart` |
| 7 | Student Profile | `lib/screens/profile_screen.dart` |
| 8 | Trust Journey (Trust-Tier Status) | `lib/screens/trust_tier_screen.dart` |

## Folder structure

```
lib/
  main.dart            App start
  core/                Colors, theme, routes
  models/              Job, TrustTier
  data/                Dummy data (mock_data.dart)
  widgets/             Reusable widgets (button, text field, badge, card...)
  screens/             8 screens
```

## Test karne ke tips

- Login / Sign Up: student ke liye email `.edu.pk` par khatam honi chahiye
  (e.g. `ali@students.comsats.edu.pk`). Password kam az kam 6 characters.
- Sign Up ke baad koi bhi 6-digit code chal jata hai.
- Home: "Gigs / Jobs / Startups" aur categories filter karte hain.
- "Verified Pro only" wali posts locked hain (user abhi Active Member hai).

## Design system

- Primary: Deep green `#0E5A4F`, Accent: Emerald `#16C79A`
- Blue = Active Member, Gold = Verified Pro
- Font: Plus Jakarta Sans (Urdu text: Noto Nastaliq Urdu)
- Saare colors `lib/core/app_colors.dart` mein hain, wahan se ek jagah badal sakte hain.
