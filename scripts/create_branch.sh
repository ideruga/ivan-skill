#!/usr/bin/env bash
set -euo pipefail

INPUT=$(cat)
ISSUE=$(echo "$INPUT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['issue_number'])")
SLUG=$(echo "$INPUT"  | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('title_slug','fix'))")
BASE=$(echo "$INPUT"  | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('base_branch','main'))")

BRANCH="ivan/issue-${ISSUE}-${SLUG}"

git fetch origin "${BASE}"

if git show-ref --verify --quiet "refs/heads/${BRANCH}"; then
  git checkout "${BRANCH}"
else
  git checkout -b "${BRANCH}" "origin/${BASE}"
fi

git push -u origin "${BRANCH}" 2>/dev/null || true

echo "{\"branch\": \"${BRANCH}\", \"status\": \"ready\"}"
