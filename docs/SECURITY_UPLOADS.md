# Upload security — remaining step (signed uploads)

Current state (27 Dec 2026): uploads use the Cloudinary unsigned
preset `talaash_unsigned`. Anyone who extracts the preset name from
the app can upload to the cloud account (quota abuse, junk media).
Firestore rules now stop a member queueing another member's media
for deletion (own `talaash/{uid}/` folder only), but the unsigned
preset itself cannot be fixed from app code.

Exact fix, in order:
1. Deploy a small signing endpoint the app can call with the
   user's Firebase ID token (e.g. a Cloud Function
   `signCloudinaryUpload`): verify the token, then return
   `{timestamp, signature, apiKey, folder: talaash/{uid}/...}`
   signed with the Cloudinary API secret kept server-side only.
2. In the Cloudinary console, create a signed upload preset (or
   use signed requests without a preset) and restrict allowed
   formats / max size there as well.
3. Change `CloudinaryMediaRepository._upload` to fetch the
   signature first and send `api_key`, `timestamp`, `signature`
   instead of `upload_preset`.
4. Only after the signed build is live for everyone, delete or
   disable the `talaash_unsigned` preset in the Cloudinary console.
   Deleting it before the signed build ships breaks all uploads.
5. Rotate the Cloudinary API secret if it was ever shared.
