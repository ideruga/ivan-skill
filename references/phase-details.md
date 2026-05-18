# Ivan — Detailed Phase Instructions

This file contains the full subagent prompts, error-handling logic, and fallback commands for each phase of Ivan's 7-phase development cycle. Load this file when executing a specific phase node in the flow.

---

## Pre-flight Checks

Before starting Phase 1, verify the environment is ready. If any check fails, surface the failure to the user immediately with the suggested fix.

1. **GitHub CLI authentication**
   - Command: `gh auth status`
   - Expected: returns exit code 0
   - Fix: `gh auth login`

2. **MCP servers available**
   - Command: `kimi mcp list`
   - Expected: shows `github` (and `jira` if a Jira ticket was detected)
   - Fix: Start the missing MCP server(s) or check `~/.kimi/mcp.json`

3. **Git remote configured**
   - Command: `git remote -v`
   - Expected: shows an `origin` remote
   - Fix: `git remote add origin <url>`

---

## Ticket Source Detection

Parse `$ARGUMENTS` (the text the user typed after `/flow:ivan`):

1. **GitHub Issue**
   - Matches: `github issue <N>`, `issue <N>`, `#<N>`, or any URL containing `github.com/.../issues/<N>`.
   - Extract `ISSUE_NUMBER`.
   - Extract repo name if provided (e.g., "in the lang_chat project"); otherwise infer from `git remote -v`.

2. **Jira Ticket**
   - Matches: uppercase project key followed by hyphen and digits (e.g., `PROJ-123`).
   - Extract `ISSUE_KEY`.
   - Jira base URL is assumed to be configured in the MCP server; no extra parsing needed.

3. **Ambiguous / Missing**
   - If no clear identifier is found, ask the user one clarifying question: *"Which ticket should I implement? Please provide a GitHub issue number or Jira key."*

---

## Phase 1 — Read Ticket

**Purpose:** Fetch and summarize the ticket so the user can confirm scope before any code is written.

**Subagent prompt:**

> Read the ticket identified as `$TICKET_REF` from `$SOURCE` (`github` or `jira`).
> Return a structured summary containing:
> - `title`: ticket title
> - `description`: full description, sanitized to plain text
> - `acceptance_criteria`: bullet list
> - `labels`: labels or components
> - `dependencies`: linked issues or blockers
>
> Use the GitHub MCP tool `get_issue` for GitHub, or the Jira MCP equivalent for Jira.
> Return ONLY the structured summary; do not add commentary.

**Orchestrator action after subagent returns:**
- Present the summary to the user.
- Ask: *"Does this match what you intended to implement? Any scope changes before I proceed?"*
- If the user requests changes, loop back to Phase 1 with the updated context.

---

## Phase 2 — Branch Setup

**Purpose:** Create an idempotent feature branch and push it to origin.

**Preferred method (plugin tool):**

If the `ivan_create_branch` tool is available, invoke it with:
- `issue_number`: from Phase 1
- `title_slug`: kebab-case slug derived from the ticket title (first 40 chars)
- `base_branch`: usually `main`, infer from `git symbolic-ref refs/remotes/origin/HEAD` if unsure

**Fallback method (inline shell):**

```bash
BRANCH="ivan/issue-${ISSUE_NUMBER}-$(echo "$TITLE" | tr '[:upper:]' '[:lower:]' | tr ' ' '-' | tr -cd '[:alnum:]-' | cut -c1-40)"
git fetch origin
git checkout -b "$BRANCH" origin/main 2>/dev/null || git checkout "$BRANCH"
git push -u origin "$BRANCH"
```

**Orchestrator action:**
- Report the branch name to the user.
- Ask: *"Branch `$BRANCH` is ready. Shall I proceed with writing the functional spec?"*

---

## Phase 3 — Functional Spec

**Purpose:** Write a detailed functional specification document and commit it.

**Subagent prompt:**

> You are a spec-writer subagent. Write a functional specification for ticket `$TICKET_REF`.
> Inputs:
> - Ticket summary (below)
> - Relevant existing code context (file paths and snippets provided below)
>
> Produce a file at `docs/ivan/specs/YYYY-MM-DD-issue-{N}.md` using the template in `references/spec-template.md`.
> Fill in every section concretely. Do not leave placeholder text.
>
> After writing the file, return ONLY the file path and a one-sentence confirmation.

**Inputs to pass:**
- Ticket summary (from Phase 1)
- Relevant code context: use `grep` or `glob` to identify likely impacted files, then pass their contents (truncated if >100 lines per file)

**Commit:**
```bash
git add docs/ivan/specs/YYYY-MM-DD-issue-{N}.md
git commit -m "docs(issue-{N}): add functional spec"
```

**Orchestrator action:**
- Present the spec path.
- Ask: *"Please review the functional spec. Any changes before I write the implementation plan?"*
- Loop back to Phase 3 if changes are requested.

---

## Phase 4 — Implementation Plan

**Purpose:** Break the spec into small, verifiable tasks (2–5 min each).

**Subagent prompt:**

> You are a plan-writer subagent. Write an implementation plan for ticket `$TICKET_REF`.
> Inputs:
> - Approved functional spec file path: `$SPEC_PATH`
> - Project file tree (top 2 levels only)
> - Tech stack from README, package.json, requirements.txt, or similar
>
> Produce a file at `docs/ivan/plans/YYYY-MM-DD-issue-{N}-plan.md` using the template in `references/plan-template.md`.
> Each task must include:
> - `[ ]` checkbox
> - Exact file path(s) to modify
> - Exact code to write or change (provide the actual code, not descriptions)
> - Test command and expected output
> - Estimated time (2–5 minutes)
>
> After writing the file, return ONLY the file path and a one-sentence confirmation.

**Commit:**
```bash
git add docs/ivan/plans/YYYY-MM-DD-issue-{N}-plan.md
git commit -m "docs(issue-{N}): add implementation plan"
```

**Orchestrator action:**
- Present the plan path.
- Ask: *"Plan is ready at `$PLAN_PATH`. Review and approve, or request changes."*
- Loop back to Phase 4 if changes are requested.

---

## Phase 5 — Implementation

**Purpose:** Execute each task in the plan sequentially, running tests after each task.

**Algorithm:**

```
for each unchecked task in plan (in order):
  1. Dispatch fresh impl-subagent with:
     - task description and file paths
     - contents of the specific files to modify
     - the project's test command
  2. Subagent writes code and runs the task's test command
  3. If tests pass → mark task [x] and continue
  4. If tests fail → retry ONCE with the error as additional context
  5. If second attempt fails → surface to user with the error and stop

after all tasks:
  run the FULL test suite once more
  if failures → surface to user
```

**Subagent prompt:**

> You are an implementation subagent. Your ONLY job is to complete the single task below.
> Do not touch unrelated files. Do not refactor code outside the task scope.
>
> **Task:**
> {task description}
>
> **Files to modify:**
> {file paths}
>
> **Current file contents:**
> {contents}
>
> **Test command:**
> {test command}
>
> **Expected output:**
> {expected output}
>
> Make the minimal change required to satisfy the task and pass the test.
> Return a brief summary: what changed and whether the test passed.

**Orchestrator action:**
- Update the plan markdown in-place to mark tasks `[x]` or `[ ]`.
- If the user is surfaced an error, ask: *"Task X failed after retry. How would you like to proceed?"*

---

## Phase 6 — Review

**Purpose:** Two-stage review — spec compliance first, code quality second.

**Subagent prompt:**

> You are a review subagent. Perform a structured review of the implemented changes.
> Inputs:
> - Functional spec file path: `$SPEC_PATH`
> - Git diff since base: output of `git diff origin/main...HEAD`
> - List of modified files
>
> Review checks (in order):
> 1. **Spec compliance:** Does every acceptance criterion have corresponding implementation and tests?
> 2. **Code quality:** Naming conventions, error handling, no obvious duplication, no leftover TODOs.
> 3. **Test coverage:** Are edge cases from the spec tested?
>
> Return a structured report:
> - `passed`: true/false
> - `issues`: bullet list of specific problems found, with file paths and line numbers if applicable
> - `recommendations`: optional improvements not required for approval

**Orchestrator action:**
- If `passed` is true → proceed to Phase 7.
- If issues are found → list them to the user and ask: *"Review found issues. Shall I fix them now?"*
- If yes → return to Phase 5 for the relevant tasks only.

---

## Phase 7 — Commit and PR

**Purpose:** Stage all changes, commit with conventional commits, push, and open a PR.

**Commit:**
```bash
git add -A
git commit -m "feat(issue-${ISSUE_NUMBER}): ${TITLE}"
```

**Preferred method (plugin tool):**

Invoke `ivan_open_pr` with:
- `title`: PR title (usually same as ticket title)
- `body`: PR body rendered from `references/pr-body-template.md`
- `base_branch`: `main` (or inferred default branch)
- `draft`: `true` (default; safer for team workflows)

**Fallback method (inline shell):**

```bash
gh pr create --title "$TITLE" --body "$BODY" --base "$BASE" --draft
```

**Orchestrator action:**
- Ask: *"Ready to push and open the PR? I'll push branch `$BRANCH` and open a draft PR targeting `$BASE`."*
- If confirmed → push branch and create PR.
- If not confirmed → wait for user input; do not push.

---

## Error Handling & Escalation

| Scenario | Action |
|---|---|
| MCP server unreachable | Surface to user immediately; suggest checking `kimi mcp list`. |
| `gh` CLI not authenticated | Surface to user; suggest running `gh auth login`. |
| Branch already exists and has diverged | Ask user whether to reset, rename, or abort. |
| Tests fail on retry | Surface error to user; do not silently proceed. |
| User cancels at checkpoint | Stop gracefully; preserve existing work (specs/plans already committed). |
| Git working directory dirty before Phase 7 | Stage and commit as-is, or ask user to stash. Prefer asking. |
