"""
Post OpenGrep findings as inline comments on a Bitbucket pull request.

This script reads findings from ``opengrep-results.json`` and creates inline
comments on the current pull request using Bitbucket's API. It skips duplicate
comments and exits early when no pull request context or findings are present.
"""

import json
import os
import sys

import requests

WORKSPACE = os.environ["BITBUCKET_WORKSPACE"]
REPO_SLUG = os.environ["BITBUCKET_REPO_SLUG"]
PR_ID = os.environ.get("BITBUCKET_PR_ID")
TOKEN = os.environ["BB_TOKEN"]

if not PR_ID:
    print("Not running on a PR, skipping comment posting.")
    sys.exit(0)

API_BASE = f"https://api.bitbucket.org/2.0/repositories/{WORKSPACE}/{REPO_SLUG}/pullrequests/{PR_ID}"
HEADERS = {
    "Authorization": f"Bearer {TOKEN}",
    "Content-Type": "application/json",
}

with open("opengrep-results.json") as f:
    data = json.load(f)

print(f"OpenGrep JSON keys: {list(data.keys())}")

# OpenGrep may use 'results' or 'findings' depending on version
results = data.get("results") or data.get("findings", [])
print(f"Findings count: {len(results)}")
if not results:
    print("No findings to comment on.")
    sys.exit(0)

# Optional: avoid duplicate comments on re-runs
existing = requests.get(f"{API_BASE}/comments?pagelen=100", headers=HEADERS).json()
existing_texts = {
    c["content"]["raw"] for c in existing.get("values", []) if c.get("inline")
}

for r in results:
    path = r["path"]
    start_line = r["start"]["line"]
    rule_id = r.get("check_id", "unknown-rule")
    message = r.get("extra", {}).get("message", "").strip()
    severity = r.get("extra", {}).get("severity", "INFO")
    body = f"**🔎 OpenGrep [{severity}] `{rule_id}`**\n\n{message}"

    if body in existing_texts:
        continue  # already posted

    payload = {
        "content": {"raw": body},
        "inline": {"path": path, "to": start_line},
    }

    resp = requests.post(API_BASE + "/comments", headers=HEADERS, json=payload)
    if resp.status_code >= 300:
        print(
            f"Failed to comment on {path}:{start_line} -> {resp.status_code} {resp.text}"
        )
    else:
        print(f"Commented on {path}:{start_line}")