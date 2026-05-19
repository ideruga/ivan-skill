---
name: create-functional-spec
description: |
  Write a detailed functional specification document for a ticket and commit it.
  Use after reading a ticket and before writing an implementation plan.
---

# Create Functional Spec

## Purpose
Write a detailed functional specification document and commit it.

## Inputs
- `ticket_ref`: ticket or issue reference
- `ticket_summary`: structured summary from read-github-issue or read-jira-ticket
- `code_context`: relevant existing code (file paths and snippets, truncated if >100 lines per file)

## Instructions

1. Write a file at `docs/ivan/specs/YYYY-MM-DD-issue-{N}.md` using the template in `references/spec-template.md`.
2. Fill in every section concretely. Do not leave placeholder text.
3. After writing the file, stage and commit it:
   ```bash
   git add docs/ivan/specs/YYYY-MM-DD-issue-{N}.md
   git commit -m "docs(issue-{N}): add functional spec"
   ```
4. Return ONLY the file path and a one-sentence confirmation.

## Output
- File path of the written spec.
