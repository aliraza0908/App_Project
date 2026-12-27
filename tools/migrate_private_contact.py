#!/usr/bin/env python3
"""Move legacy public phone/email off users/{uid} profile docs.

Old accounts may still carry `email` / `phone` fields on the
signed-in-readable profile document. The app now keeps them in
users/{uid}/private/contact and users/{uid}/private/phone and
self-migrates on login, but accounts that never log in again stay
exposed until this admin migration runs.

DRY RUN BY DEFAULT: prints a report (counts + uids, never the
email/phone values) and changes nothing.

    FIRESTORE_ACCESS_TOKEN=... python3 tools/migrate_private_contact.py
    FIRESTORE_ACCESS_TOKEN=... python3 tools/migrate_private_contact.py --apply

--apply copies email -> private/contact, phone -> private/phone
(only where the private doc does not already hold a value), then
deletes the public fields. Run the dry run first, keep its
report, and only then apply. Token: gcloud auth print-access-token
with a project Owner account. Never commit the token or report
with personal data (this report contains uids only).
"""
import argparse
import json
import os
import sys
import urllib.request

PROJECT = os.environ.get("FIRESTORE_PROJECT", "talaash-79c42")
BASE = (
    f"https://firestore.googleapis.com/v1/projects/{PROJECT}"
    "/databases/(default)/documents"
)


def req(method, path, token, body=None):
    data = json.dumps(body).encode() if body is not None else None
    r = urllib.request.Request(
        f"{BASE}{path}",
        data=data,
        method=method,
        headers={
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
        },
    )
    try:
        with urllib.request.urlopen(r) as resp:
            return json.loads(resp.read() or b"{}")
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return None
        raise


def field(doc, name):
    v = (doc or {}).get("fields", {}).get(name, {})
    return v.get("stringValue", "").strip()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apply", action="store_true",
                    help="actually migrate (default: dry run)")
    args = ap.parse_args()
    token = os.environ.get("FIRESTORE_ACCESS_TOKEN", "")
    if not token:
        sys.exit("Set FIRESTORE_ACCESS_TOKEN (project Owner). "
                 "Nothing was read or changed.")

    users, page = [], ""
    while True:
        q = f"/users?pageSize=300" + (f"&pageToken={page}" if page else "")
        out = req("GET", q, token) or {}
        users += out.get("documents", [])
        page = out.get("nextPageToken", "")
        if not page:
            break

    exposed = []
    for doc in users:
        uid = doc["name"].rsplit("/", 1)[-1]
        email, phone = field(doc, "email"), field(doc, "phone")
        if email or phone:
            exposed.append((uid, bool(email), bool(phone)))

    print(f"users scanned: {len(users)}")
    print(f"profiles with public email/phone: {len(exposed)}")
    for uid, has_email, has_phone in exposed:
        print(f"  {uid} email={has_email} phone={has_phone}")

    if not args.apply:
        print("DRY RUN: nothing changed. Re-run with --apply to migrate.")
        return

    done = 0
    for doc in users:
        uid = doc["name"].rsplit("/", 1)[-1]
        email, phone = field(doc, "email"), field(doc, "phone")
        if not email and not phone:
            continue
        if email:
            cur = req("GET", f"/users/{uid}/private/contact", token)
            if not field(cur, "email"):
                req("PATCH",
                    f"/users/{uid}/private/contact"
                    "?updateMask.fieldPaths=email",
                    token, {"fields": {"email": {"stringValue": email}}})
        if phone:
            cur = req("GET", f"/users/{uid}/private/phone", token)
            if not field(cur, "phone"):
                req("PATCH",
                    f"/users/{uid}/private/phone"
                    "?updateMask.fieldPaths=phone",
                    token, {"fields": {"phone": {"stringValue": phone}}})
        masks = "".join(
            f"&updateMask.fieldPaths={f}"
            for f in ("email", "phone") if field(doc, f))
        req("PATCH", f"/users/{uid}?{masks[1:]}", token, {"fields": {}})
        done += 1
    print(f"migrated profiles: {done}")


if __name__ == "__main__":
    main()
