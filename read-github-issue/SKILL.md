---
name: read-github-issue
description: |
  Fetch and summarize a GitHub issue using the GitHub MCP server.
  Use when the ticket source is a GitHub issue and you need the title,
  description, acceptance criteria, labels, and dependencies.
---

# Read GitHub Issue

## Purpose
Fetch and summarize a GitHub issue so the user can confirm scope before any code is written.

## Pre-flight Checks
1. **GitHub CLI authentication** — `gh auth status` (exit code 0 expected). Fix: `gh auth login`.
2. **MCP servers available** — `kimi mcp list` should show `github`. Fix: start the missing MCP server or check `~/.kimi/mcp.json`.
3. **Git remote configured** — `git remote -v` should show an `origin` remote. Fix: `git remote add origin <url>`.

## Instructions

1. Use the GitHub MCP tool `get_issue` to fetch the issue identified by the provided issue number and repository.
2. Return a structured summary containing:
   - `title`: issue title
   - `description`: full description, sanitized to plain text
   - `acceptance_criteria`: bullet list
   - `labels`: labels
   - `dependencies`: linked issues or blockers
3. Return ONLY the structured summary; do not add commentary.

## Error Handling
- If the MCP server is unreachable, surface the failure immediately and suggest checking `kimi mcp list`.
- If `gh` CLI is not authenticated, surface immediately and suggest running `gh auth login`.
