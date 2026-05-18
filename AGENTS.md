# Agent Guide — Ivan Skill

> This file is for AI coding agents. It describes the project as it actually exists, not as it is planned to be.

## Project Overview

This repository contains the design specification for **Ivan** — a Kimi Code CLI skill (and optional plugin) that automates the full software development lifecycle from ticket reading to merged-ready PR.

At the time of writing, the repository is **spec-only**. It contains a single comprehensive design document and has no executable build artifacts, package manifests, or CI configuration yet.

## Current Repository State

```
ivan-skill/
├── .git/                          # Fresh Git repository
└── spec/
    └── Ivan  Building a Full Dev-Cycle Skill for Kimi Code.md
```

The `spec/` directory holds the authoritative design document. It covers:

- The distinction between Skills, Flow Skills, and Plugins in Kimi Code CLI.
- Prerequisites (GitHub MCP Server, optional Jira MCP Server, `gh` CLI).
- The intended directory layout once implemented.
- A 7-phase execution architecture (Ticket Read → Branch Setup → Functional Spec → Implementation Plan → Implementation → Review → Commit + PR).
- Draft contents for `SKILL.md`, `plugin.json`, and helper shell scripts (`create_branch.sh`, `open_pr.sh`).
- Installation and invocation examples.
- Troubleshooting matrix.

## Technology Stack

Because this is a Kimi Code extension, the "runtime" is the Kimi CLI itself. The implementation artifacts are:

- **Markdown** (`SKILL.md`) — Flow skill definition and orchestration prompts.
- **JSON** (`plugin.json`) — Plugin tool declarations.
- **Bash** (`scripts/*.sh`) — Thin shell wrappers for Git and GitHub CLI operations.
- **Python 3** — One-liners inside Bash scripts for JSON parsing (`sys.stdin` → `json.load`).

There is **no** `pyproject.toml`, `package.json`, `Cargo.toml`, `Makefile`, or equivalent traditional build manifest. The project does not compile to a binary or publish to a language package registry.

## Intended Architecture (Per Spec)

Once implemented, the artifact should be installable at:

```
~/.kimi/plugins/ivan/
├── plugin.json          # Tool declarations
├── SKILL.md             # Flow skill with Mermaid diagram
├── config.json          # Credential injection template (optional)
└── scripts/
    ├── create_branch.sh # Idempotent branch creation
    └── open_pr.sh       # PR creation via gh CLI
```

A skill-only variant can live at `~/.config/agents/skills/ivan/SKILL.md` for compatibility with Claude Code, Codex CLI, and Kiro.

### 7-Phase Flow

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

### Installation (Manual)
```bash
mkdir -p ~/.kimi/plugins/ivan/scripts
# Copy plugin.json, SKILL.md, and scripts/*.sh into place
chmod +x ~/.kimi/plugins/ivan/scripts/*.sh
kimi plugin install ~/.kimi/plugins/ivan
```

### Testing
No automated unit test suite exists. The spec recommends smoke-testing after any `kimi` CLI update by running:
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

## What Does Not Exist Yet

If you are asked to modify code, be aware that the following are still conceptual:

- `plugin.json`
- `SKILL.md`
- `scripts/create_branch.sh`
- `scripts/open_pr.sh`
- `scripts/jira_transition.sh`
- `docs/ivan/specs/` and `docs/ivan/plans/` directories
- Any CI/CD pipeline

The single source of truth for all planned behavior is `spec/Ivan  Building a Full Dev-Cycle Skill for Kimi Code.md`.
