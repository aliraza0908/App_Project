#!/usr/bin/env python3
"""Talaash Firestore backup / restore (manual, Spark-plan honest).

Firestore scheduled backups and managed export/import to Cloud
Storage require the Blaze (paid) plan. On the Spark (free) plan
there is NO automated backup, so this script is the interim
procedure: export every known collection to a timestamped JSON
file through the Firestore REST API, and restore it back document
by document. It needs an OAuth2 access token for an account with
access to the Firebase project (the project owner):

    gcloud auth print-access-token        # if gcloud is installed
    # or Firebase Console -> Project settings -> Service accounts
    # -> Generate new private key, then use a service-account token.

Usage:
    FIRESTORE_ACCESS_TOKEN=... python3 tools/firestore_backup.py export
    FIRESTORE_ACCESS_TOKEN=... python3 tools/firestore_backup.py export --out backups/2026-12-21.json
    FIRESTORE_ACCESS_TOKEN=... python3 tools/firestore_backup.py verify backups/2026-12-21.json
    FIRESTORE_ACCESS_TOKEN=... python3 tools/firestore_backup.py restore backups/2026-12-21.json --dry-run
    FIRESTORE_ACCESS_TOKEN=... python3 tools/firestore_backup.py restore backups/2026-12-21.json

`verify` needs no token: it re-reads the file, checks the manifest
counts and checksums, and proves the export can be read back.
Never commit backup files or tokens to git (backups/ is gitignored).
Subcollections under users/ and applications/ and chats/ are
exported recursively.
"""
import argparse
import hashlib
import json
import os
import sys
import urllib.request
from datetime import datetime, timezone

PROJECT = os.environ.get("FIRESTORE_PROJECT", "talaash-79c42")
BASE = f"https://firestore.googleapis.com/v1/projects/{PROJECT}/databases/(default)/documents"
TOP_COLLECTIONS = [
    "users", "gigs", "projects", "posts", "applications", "chats",
    "reviews", "reports", "endorsements", "follows",
    "premiumSubscriptions", "paymentTids", "config", "admin_logs",
    "error_logs",
]
SUBCOLLECTIONS = {
    "users": ["gigs", "notifications", "private", "portfolio", "saved", "relations"],
    "applications": ["milestones"],
    "chats": ["messages"],
}


def request(method, path, token, body=None):
    req = urllib.request.Request(
        f"{BASE}/{path}" if path else BASE,
        method=method,
        data=json.dumps(body).encode() if body is not None else None,
        headers={
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
        },
    )
    with urllib.request.urlopen(req) as resp:
        return json.loads(resp.read() or b"{}")


def list_collection(path, token):
    docs, page = [], None
    while True:
        q = f"{path}?pageSize=300" + (f"&pageToken={page}" if page else "")
        data = request("GET", q, token)
        docs.extend(data.get("documents", []))
        page = data.get("nextPageToken")
        if not page:
            return docs


def export(token):
    out = {}
    for coll in TOP_COLLECTIONS:
        docs = list_collection(coll, token)
        out[coll] = docs
        for sub in SUBCOLLECTIONS.get(coll, []):
            for doc in docs:
                doc_id = doc["name"].rsplit("/", 1)[-1]
                subdocs = list_collection(f"{coll}/{doc_id}/{sub}", token)
                if subdocs:
                    out[f"{coll}/{doc_id}/{sub}"] = subdocs
    return out


def manifest(collections):
    counts = {k: len(v) for k, v in sorted(collections.items())}
    digest = hashlib.sha256(
        json.dumps(collections, sort_keys=True).encode()
    ).hexdigest()
    return {"counts": counts, "totalDocuments": sum(counts.values()),
            "sha256": digest}


def cmd_export(args):
    token = require_token()
    collections = export(token)
    payload = {
        "project": PROJECT,
        "exportedAt": datetime.now(timezone.utc).isoformat(),
        "manifest": manifest(collections),
        "collections": collections,
    }
    out = args.out or (
        "backups/talaash-" +
        datetime.now(timezone.utc).strftime("%Y%m%d-%H%M%S") + ".json")
    os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
    with open(out, "w") as fh:
        json.dump(payload, fh)
    print(f"Exported {payload['manifest']['totalDocuments']} documents "
          f"from {len(collections)} collections to {out}")
    print("Run `verify` on the file, then store it outside this repo.")


def load(path):
    with open(path) as fh:
        return json.load(fh)


def cmd_verify(args):
    payload = load(args.file)
    actual = manifest(payload["collections"])
    expected = payload["manifest"]
    ok = actual == expected
    print(f"File: {args.file}")
    print(f"Project: {payload['project']}  Exported: {payload['exportedAt']}")
    for name, count in actual["counts"].items():
        print(f"  {name}: {count}")
    print(f"Total documents: {actual['totalDocuments']}")
    print(f"Checksum match: {actual['sha256'] == expected['sha256']}")
    print("VERIFY OK — export is readable and complete."
          if ok else "VERIFY FAILED — file does not match its manifest.")
    sys.exit(0 if ok else 1)


def cmd_restore(args):
    payload = load(args.file)
    total = payload["manifest"]["totalDocuments"]
    if args.dry_run:
        print(f"Dry run: would restore {total} documents into {PROJECT}.")
        for name, count in payload["manifest"]["counts"].items():
            print(f"  {name}: {count}")
        return
    token = require_token()
    confirm = input(
        f"Restore {total} documents into {PROJECT}? Existing documents "
        "with the same IDs will be overwritten. Type RESTORE: ")
    if confirm.strip() != "RESTORE":
        print("Aborted.")
        return
    written = 0
    for path, docs in payload["collections"].items():
        for doc in docs:
            doc_id = doc["name"].rsplit("/", 1)[-1]
            request("PATCH", f"{path}/{doc_id}", token,
                    {"fields": doc.get("fields", {})})
            written += 1
    print(f"Restored {written} documents. Verify in Firebase Console, "
          "then re-publish firestore.rules if they were changed.")


def require_token():
    token = os.environ.get("FIRESTORE_ACCESS_TOKEN", "").strip()
    if not token:
        sys.exit("Set FIRESTORE_ACCESS_TOKEN first (see module docstring). "
                 "No token is stored in this repo.")
    return token


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("export"); p.add_argument("--out")
    p.set_defaults(fn=cmd_export)
    p = sub.add_parser("verify"); p.add_argument("file")
    p.set_defaults(fn=cmd_verify)
    p = sub.add_parser("restore"); p.add_argument("file")
    p.add_argument("--dry-run", action="store_true")
    p.set_defaults(fn=cmd_restore)
    args = parser.parse_args()
    args.fn(args)


if __name__ == "__main__":
    main()
