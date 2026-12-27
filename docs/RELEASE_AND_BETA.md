# Release signing, TURN, migration, beta payments

## Android release keystore (not done yet)
Current APKs are debug-signed: fine for direct install/testing,
Play Store will reject them. To sign properly (Ali, on his own
laptop — the keystore and passwords must never enter git or chat):

1. `keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
2. Keep `upload-keystore.jks` backed up in two safe places.
   Losing it means the Play listing can never be updated.
3. Copy `android/key.properties.example` to `android/key.properties`
   (gitignored) and fill in the real passwords/path.
4. `flutter build appbundle --release` for Play, or
   `flutter build apk --release` for direct sharing.
   `android/app/build.gradle.kts` already picks the release
   signing config up automatically when key.properties exists.

## TURN server for calls (not configured yet)
Calls use STUN only (`lib/features/calls/data/ice_config.dart`).
Same-Wi-Fi and most home networks connect; two phones on mobile
data behind strict NAT may fail to connect. Fix: run coturn on a
small VPS (or use Twilio/Metered TURN), then build with
`--dart-define=TURN_URL=turn:... --dart-define=TURN_USERNAME=...
--dart-define=TURN_CREDENTIAL=...`. No code change needed.

## Legacy public phone/email migration
`tools/migrate_private_contact.py` — dry run by default, prints
counts/uids only. Admin runs it with a project-Owner token,
reviews the report, then re-runs with `--apply`. The app also
self-migrates each account on login; this covers dormant ones.

## Recommendation: keep payments off during beta
Manual JazzCash/Easypaisa escrow depends on an admin checking
every TID by hand. Until there is a real payment gateway (or a
staffed verification routine with same-day turnaround), taking
real money risks stuck payments and disputes that damage trust
more than a delayed launch. Suggested beta posture: marketplace
and applications open, payment submission disabled with a clear
"payments opening soon" note, escrow enabled only after the
verification routine is proven on test payments. This is a
recommendation only — payments stay as they are until Ali decides.
