# Talaash auth emails from our own address — setup guide

Goal: verification and password-reset emails come from
**alii@microx.tech** (sender name "Talaash") instead of Firebase's
default `noreply@talaash-79c42.firebaseapp.com`. This is a Firebase
Console setting only — no app update, and the SMTP password is typed
into the Console by Ali, never into chat or code.

Project: **talaash-79c42** (Firebase Console, signed in as the owner).

## Option A — Custom SMTP with Lark (recommended, uses alii@microx.tech)

1. In Lark, create an **app password** for alii@microx.tech
   (Lark settings -> Security -> App passwords). Keep it private;
   it is entered only in step 3.
2. Firebase Console -> **Security -> Authentication -> Templates**.
3. Open **SMTP settings**, toggle **Enable** on, and enter:
   - Sender address: `alii@microx.tech`
   - SMTP server host: `smtp.larksuite.com`
   - SMTP server port: `465`
   - SMTP account username: `alii@microx.tech`
   - SMTP account password: the Lark app password from step 1
   - SMTP security mode: **SSL** (port 465 = SSL; port 587 = STARTTLS)
4. Click **Save**.
5. Still on **Templates**, open each template (Email address
   verification, Password reset) with the pencil icon and set:
   - Sender name: `Talaash`
   - Reply to: `alii@microx.tech`
   - Subject (reset): `Reset your Talaash password`
   - Subject (verification): `Verify your Talaash account`
   - Password-reset body may use placeholders `%LINK%`, `%EMAIL%`,
     `%APP_NAME%`, `%DISPLAY_NAME%`.
6. Test: in the app, Forgot password -> your own email -> the reset
   email should now arrive **from alii@microx.tech**. Also create a
   test student account and check the verification email sender.

If Lark rejects the login, the usual causes are: app password not
created (the normal Lark password does not work for SMTP), or SMTP
access disabled for the mailbox in Lark admin settings.

## Option B — Custom sender domain (no SMTP password)

Firebase Console -> Security -> Authentication -> Templates ->
pencil icon on a template -> **Customize domain** -> enter
`microx.tech` -> add the DNS records Firebase shows at the domain
registrar -> verify. Emails then come from a `microx.tech` address
sent by Firebase itself. Simpler, but the mailbox is not really
ours; Option A is the real "our own email" route.

## Notes

- The app already sends auth emails with a continue URL back to
  https://aliraza0908.github.io/App_Project/, with an automatic fallback
  if that domain is ever removed from Authorized domains
  (Authentication -> Settings -> Authorized domains), so reset and
  verification emails always go out.
- Firebase never tells the app whether an email is registered
  (anti-enumeration), so the app honestly says "If an account
  exists for this email, a reset link has been sent." If nothing
  arrives: the address may not be registered, or the mail is in
  spam — custom SMTP (Option A) fixes most spam-folder cases
  because the mail is DKIM-signed by our own domain.
- Never paste the SMTP/app password into chat, code, or GitHub.
