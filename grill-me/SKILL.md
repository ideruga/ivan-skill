---
name: grill-me
description: |
  Human checkpoint skill. Present context to the user and ask a single clarifying question.
  Use at decision gates to confirm scope, approve specs/plans, or validate readiness.
---

# Grill Me

## Purpose
Act as a human checkpoint. Present information concisely and ask one question at a time.

## Inputs
- `context`: what to present (ticket summary, spec path, plan path, review issues, etc.)
- `question`: the exact question to ask the user

## Instructions

1. Present the `context` concisely.
2. Ask the `question` — one question only, never batch questions.
3. Wait for the user's response.
4. Return the user's answer verbatim, categorized as one of:
   - `approve` — user is satisfied and wants to proceed.
   - `changes_requested` — user wants modifications; include their exact feedback.
   - `question` — user asked a follow-up; include the follow-up text.
   - `abort` — user wants to stop.

## Rules
- Never proceed without explicit user confirmation.
- Never make assumptions on behalf of the user.
