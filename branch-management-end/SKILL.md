---
name: branch-management-end
description: |
  Stage all changes, commit with conventional commits, push the branch, and open a GitHub PR.
  Use when implementation and review are complete and the user confirms they are ready to PR.
---

# Branch Management — End

## Purpose
Stage all changes, commit with conventional commits, push, and open a PR.

## Inputs
- `issue_number`: issue number
- `title`: commit/PR title
- `body`: PR body
- `base_branch`: target branch (default `main`)
- `draft`: open as draft PR (default `true`)

## Instructions

1. Stage all changes and commit:
   ```bash
   git add -A
   git commit -m "feat(issue-${ISSUE_NUMBER}): ${TITLE}"
   ```
2. Push the branch.
3. Open the PR using the `ivan_open_pr` plugin tool with:
   - `title`: PR title
   - `body`: PR body rendered from `references/pr-body-template.md`
   - `base_branch`: target branch
   - `draft`: `true` (default)
4. If `ivan_open_pr` is unavailable, fallback to:
   ```bash
   gh pr create --title "$TITLE" --body "$BODY" --base "$BASE" --draft
   ```

## Output
PR URL.

## Error Handling
- If the Git working directory is dirty before committing, stage and commit as-is or ask the user to stash. Prefer asking.
- If `gh` CLI is not authenticated, surface immediately and suggest running `gh auth login`.
