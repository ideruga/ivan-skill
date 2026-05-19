---
name: branch-management-start
description: |
  Create and push a feature branch for an issue. Idempotent — safe to call if the branch already exists.
  Use when starting implementation of a ticket and a feature branch is needed.
---

# Branch Management — Start

## Purpose
Create an idempotent feature branch and push it to origin.

## Inputs
- `issue_number`: issue or ticket number
- `title_slug`: kebab-case slug derived from the ticket title (first 40 chars)
- `base_branch`: usually `main`; infer from `git symbolic-ref refs/remotes/origin/HEAD` if unsure

## Branch creation method

```bash
BRANCH="ivan/issue-${ISSUE_NUMBER}-$(echo "$TITLE" | tr '[:upper:]' '[:lower:]' | tr ' ' '-' | tr -cd '[:alnum:]-' | cut -c1-40)"
git fetch origin
git checkout -b "$BRANCH" origin/main 2>/dev/null || git checkout "$BRANCH"
git push -u origin "$BRANCH"
```

## Output
Report the branch name. Return `{"branch": "<name>", "status": "ready"}`.

## Error Handling
- If the branch already exists and has diverged, ask the user whether to reset, rename, or abort.
