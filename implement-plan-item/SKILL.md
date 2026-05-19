---
name: implement-plan-item
description: |
  Implement a single task from an implementation plan. Run tests, retry once on failure.
  Use during Phase 5 implementation to execute one plan task at a time.
---

# Implement Plan Item

## Purpose
Execute a single task from the implementation plan with minimal scope.

## Inputs
- `task_description`: the task text
- `file_paths`: exact files to modify
- `current_file_contents`: contents of the specific files to modify
- `test_command`: command to run to verify the task
- `expected_output`: expected test result

## Instructions

1. Make the minimal change required to satisfy the task and pass the test.
2. Do not touch unrelated files. Do not refactor code outside the task scope.
3. Run the provided test command.
4. If tests pass → return a brief summary of what changed and confirmation that tests passed.
5. If tests fail → retry ONCE with the error as additional context.
6. If the second attempt fails → surface the error and stop.

## Output
Brief summary: what changed and whether the test passed.
