---
name: code-review
description: |
  Perform a structured code review checking spec compliance, code quality, and test coverage.
  Use after implementation is complete and before opening a PR.
---

# Code Review

## Purpose
Two-stage review — spec compliance first, code quality second.

## Inputs
- `spec_path`: functional spec file path
- `git_diff`: output of `git diff origin/main...HEAD`
- `modified_files`: list of modified files

## Instructions

1. Perform review checks in order:
   1. **Spec compliance:** Does every acceptance criterion have corresponding implementation and tests?
   2. **Code quality:** Naming conventions, error handling, no obvious duplication, no leftover TODOs.
   3. **Test coverage:** Are edge cases from the spec tested?
2. Return a structured report:
   - `passed`: true/false
   - `issues`: bullet list of specific problems found, with file paths and line numbers if applicable
   - `recommendations`: optional improvements not required for approval

## Output
Structured report in the format above.
