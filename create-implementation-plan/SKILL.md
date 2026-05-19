---
name: create-implementation-plan
description: |
  Write an implementation plan that breaks a functional spec into small, verifiable tasks.
  Use after a functional spec is approved and before implementation begins.
---

# Create Implementation Plan

## Purpose
Break the spec into small, verifiable tasks (2–5 min each).

## Inputs
- `ticket_ref`: ticket or issue reference
- `spec_path`: approved functional spec file path
- `project_tree`: top 2 levels of the project file tree
- `tech_stack`: from README, package.json, requirements.txt, or similar

## Instructions

1. Write a file at `docs/ivan/plans/YYYY-MM-DD-issue-{N}-plan.md` using the template in `references/plan-template.md`.
2. Each task must include:
   - `[ ]` checkbox
   - Exact file path(s) to modify
   - Exact code to write or change (provide the actual code, not descriptions)
   - Test command and expected output
   - Estimated time (2–5 minutes)
3. After writing the file, stage and commit it:
   ```bash
   git add docs/ivan/plans/YYYY-MM-DD-issue-{N}-plan.md
   git commit -m "docs(issue-{N}): add implementation plan"
   ```
4. Return ONLY the file path and a one-sentence confirmation.

## Output
- File path of the written plan.
