---
name: read-jira-ticket
description: |
  Fetch and summarize a Jira ticket using the Jira MCP server.
  Use when the ticket source is a Jira ticket (e.g., PROJ-123) and you need the title,
  description, acceptance criteria, labels, and dependencies.
---

# Read Jira Ticket

## Purpose
Fetch and summarize a Jira ticket so the user can confirm scope before any code is written.

## Pre-flight Checks
1. **GitHub CLI authentication** — `gh auth status` (exit code 0 expected). Fix: `gh auth login`.
2. **MCP servers available** — `kimi mcp list` should show `jira`. Fix: start the missing MCP server or check `~/.kimi/mcp.json`.
3. **Git remote configured** — `git remote -v` should show an `origin` remote. Fix: `git remote add origin <url>`.

## Instructions

1. Use the Jira MCP equivalent of `get_issue` to fetch the ticket identified by the provided Jira key.
2. Return a structured summary containing:
   - `title`: ticket title
   - `description`: full description, sanitized to plain text
   - `acceptance_criteria`: bullet list
   - `labels`: labels or components
   - `dependencies`: linked issues or blockers
3. Return ONLY the structured summary; do not add commentary.

## Error Handling
- If the MCP server is unreachable, surface the failure immediately and suggest checking `kimi mcp list`.
- If `gh` CLI is not authenticated, surface immediately and suggest running `gh auth login`.
