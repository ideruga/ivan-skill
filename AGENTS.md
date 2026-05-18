# Agent Guide — Ivan Skill

> This file is for AI coding agents. It describes the project as it actually exists, not as it is planned to be.

## Project Overview

This repository contains **Ivan** — a Kimi Code CLI skill (and optional plugin) that automates the full software development lifecycle from ticket reading to merged-ready PR.

The repo is a complete, installable plugin with executable artifacts, reference templates, and documentation. It is no longer spec-only.

## Current Repository State

```
ivan-skill/
├── .gitattributes              # Enforces LF line endings for .sh and .md
├── AGENTS.md                   # This file
├── README.md                   # GitHub-visible overview
├── plugin.json                 # Tool declarations (ivan_create_branch, ivan_open_pr)
├── SKILL.md                    # Flow skill definition with Mermaid diagram
├── scripts/
│   ├── create_branch.sh        # Idempotent branch creation
│   └── open_pr.sh              # Push branch + open GitHub PR via gh CLI
└── references/
    ├── original-specification.md   # Preserved design document
    ├── phase-details.md            # Full subagent prompts and fallback commands
    ├── spec-template.md            # Template for functional specs
    ├── plan-template.md            # Template for implementation plans
    └── pr-body-template.md         # Template for PR descriptions
```

## Technology Stack

Because this is a Kimi Code extension, the "runtime" is the Kimi CLI itself. The implementation artifacts are:

- **Markdown** (`SKILL.md`) — Flow skill definition and orchestration prompts.
- **JSON** (`plugin.json`) — Plugin tool declarations.
- **Bash** (`scripts/*.sh`) — Thin shell wrappers for Git and GitHub CLI operations.
- **Python 3** — One-liners inside Bash scripts for JSON parsing (`sys.stdin` → `json.load`).

There is **no** `pyproject.toml`, `package.json`, `Cargo.toml`, `Makefile`, or equivalent traditional build manifest. The project does not compile to a binary or publish to a language package registry.

## Installation

Local path install (already tested):
```bash
kimi plugin install .
```

Versioned install via Git URL:
```bash
kimi plugin install https://github.com/<user>/ivan-skill.git@v1.2.0
```

## 7-Phase Flow

1. **Read Ticket** — Dispatch subagent to summarize a GitHub issue or Jira ticket.
2. **Branch Setup** — Create and push a feature branch (`ivan/issue-N-slug`).
3. **Functional Spec** — Write `docs/ivan/specs/YYYY-MM-DD-issue-N.md` and commit.
4. **Implementation Plan** — Write `docs/ivan/plans/YYYY-MM-DD-issue-N-plan.md` and commit.
5. **Implementation** — For each plan task, dispatch a fresh impl-subagent, run tests, retry once on failure.
6. **Review** — Check spec compliance, code quality, and test coverage.
7. **Commit + PR** — Stage, commit with conventional commits, push, and open a PR.

Human checkpoints exist after Phases 1, 3, 4, and 7.

## Build, Test, and Deploy

### Build
There is no build step. Files are copied as-is into the Kimi plugins directory.

### Testing
No automated unit test suite exists. Smoke-test after any `kimi` CLI update by running:
```
/flow:ivan implement github issue 1 in <test-repo>
```
and stepping through the checkpoints.

### Deployment
Deployment is `kimi plugin install` (local path or Git URL). Versioning is recommended via Git tags so users can pin:
```bash
kimi plugin install https://github.com/<user>/ivan-skill.git@v1.2.0
```

## Code Style Guidelines

- **Shell scripts**: Use `#!/usr/bin/env bash` and `set -euo pipefail`. Read JSON from `stdin` and echo JSON to `stdout`.
- **SKILL.md frontmatter**: Keep `name`, `description`, `type: flow`, and `compatibility` fields current. The `description` field drives auto-activation matching, so it must explicitly mention "ticket" or "issue" to avoid false triggers.
- **Commits**: The spec recommends conventional commits (e.g., `feat(issue-N): title`, `docs(issue-N): add functional spec`).

## Security Considerations

- The `plugin.json` tools invoke shell scripts that run `git` and `gh` commands. Do not pass unsanitized user input directly into shell commands.
- MCP server tokens (`GITHUB_PERSONAL_ACCESS_TOKEN`, `JIRA_API_TOKEN`) are injected via environment variables at the MCP server level, not stored inside this repository.
- The `config.json` mentioned in the spec is a template only; real credentials should never be committed.
