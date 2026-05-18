#!/usr/bin/env bash
set -euo pipefail

INPUT=$(cat)
TITLE=$(echo "$INPUT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['title'])")
BODY=$(echo "$INPUT"  | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['body'])")
BASE=$(echo "$INPUT"  | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('base_branch','main'))")
DRAFT=$(echo "$INPUT" | python3 -c "import sys,json; d=json.load(sys.stdin); print('--draft' if d.get('draft') else '')")

git push

PR_URL=$(gh pr create --title "$TITLE" --body "$BODY" --base "$BASE" $DRAFT)

echo "{\"pr_url\": \"${PR_URL}\"}"
