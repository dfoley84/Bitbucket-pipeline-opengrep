#!/usr/bin/env bash
set -e

# Bitbucket pipes get variables as env vars automatically, matching pipe.yml names
export OPENGREP_CONFIG="${OPENGREP_CONFIG:-}"
export FAIL_ON_FINDINGS="${FAIL_ON_FINDINGS:-true}"
export SCAN_CHANGED_FILES_ONLY="${SCAN_CHANGED_FILES_ONLY:-true}"

if [ -z "$BB_TOKEN" ]; then
  echo "BB_TOKEN is required"
  exit 1
fi

git config --global --add safe.directory /opt/atlassian/pipelines/agent/build

# Re-point origin to HTTPS with token auth so git works inside the pipe container
# (the Pipelines SSH proxy on localhost:29418 is not accessible from within a pipe)
git remote set-url origin "https://x-token-auth:${BB_TOKEN}@bitbucket.org/${BITBUCKET_WORKSPACE}/${BITBUCKET_REPO_SLUG}.git"

# Compute merge-base for baseline diff scanning (can be disabled via SCAN_CHANGED_FILES_ONLY=false)
if [ "${SCAN_CHANGED_FILES_ONLY}" = "true" ] && [ -n "$BITBUCKET_PR_DESTINATION_BRANCH" ]; then
  git fetch origin "$BITBUCKET_PR_DESTINATION_BRANCH" --depth=50 2>/dev/null || \
      git fetch origin "$BITBUCKET_PR_DESTINATION_BRANCH"
  export BASELINE=$(git merge-base "origin/${BITBUCKET_PR_DESTINATION_BRANCH}" HEAD)
  echo "Baseline commit: $BASELINE"
else
  echo "Scanning full repository (no baseline)"
  export BASELINE=""
fi

bash /run_scan.sh
python /pr_comment.py

EXIT_CODE=$(cat opengrep_exit_code.txt)

if [ "$FAIL_ON_FINDINGS" = "true" ]; then
  exit "$EXIT_CODE"
else
  exit 0
fi