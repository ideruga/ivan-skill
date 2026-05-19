# Agent Guide — Ivan Skill

> This file is for AI coding agents. It describes the project as it actually exists, not as it is planned to be.

## Project Overview

This repository contains **Ivan** — a Kimi Code CLI multi-skill plugin that automates the full software development lifecycle from ticket reading to merged-ready PR.

The repo is a complete, installable plugin with executable artifacts, reference templates, and documentation. It is no longer spec-only. It follows a **multi-skill architecture**: the main `ivan` skill is a thin flow orchestrator, and each major phase is a dedicated sub-skill.

## Current Repository State

```
ivan-skill/
├── .gitattributes              # Enforces LF line endings for .sh and .md
├── AGENTS.md                   # This file
├── README.md                   # GitHub-visible overview
├── plugin.json                 # Plugin tool declarations (ivan_create_branch, ivan_open_pr)
├── scripts/
│   ├── create_branch.sh        # Idempotent branch creation
│   └── open_pr.sh              # Push branch + open GitHub PR via gh CLI
├── references/
│   └── original-specification.md   # Preserved design document
├── ivan/
│   └── SKILL.md                # Flow orchestrator (metadata + Mermaid only)
├── read-github-issue/
│   └── SKILL.md                # Phase 1a: Fetch & summarize GitHub issue
├── read-jira-ticket/
│   └── SKILL.md                # Phase 1b: Fetch & summarize Jira ticket
├── branch-management-start/
│   └── SKILL.md                # Phase 2: Create & push feature branch
├── create-functional-spec/
│   ├── SKILL.md                # Phase 3: Write functional spec
│   └── references/
│       └── spec-template.md
├── create-implementation-plan/
│   ├── SKILL.md                # Phase 4: Write implementation plan
│   └── references/
│       └── plan-template.md
├── implement-plan-item/
│   └── SKILL.md                # Phase 5: Implement a single plan task
├── code-review/
│   └── SKILL.md                # Phase 6: Spec compliance & code quality review
├── branch-management-end/
│   ├── SKILL.md                # Phase 7: Commit, push, open PR
│   └── references/
│       └── pr-body-template.md
└── grill-me/
    └── SKILL.md                # Human checkpoint / Q&A skill
```

## Technology Stack

Because this is a Kimi Code extension, the "runtime" is the Kimi CLI itself. The implementation artifacts are:

- **Markdown** (`*/SKILL.md`) — Skill definitions. The main `ivan/SKILL.md` is a `type: flow`; all others are standard skills.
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
kimi plugin install https://github.com/<user>/ivan-skill.git@v2.0.0
```

## 7-Phase Flow (Skill Orchestration)

1. **Read Ticket** — Invoke `/skill:read-github-issue` or `/skill:read-jira-ticket`.
2. **Branch Setup** — Invoke `/skill:branch-management-start`.
3. **Functional Spec** — Invoke `/skill:create-functional-spec`.
4. **Implementation Plan** — Invoke `/skill:create-implementation-plan`.
5. **Implementation** — For each task, invoke `/skill:implement-plan-item`.
6. **Review** — Invoke `/skill:code-review`.
7. **Commit + PR** — Invoke `/skill:branch-management-end`.

Human checkpoints exist after Phases 1, 3, 4, and 7. Each checkpoint invokes `/skill:grill-me`.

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
kimi plugin install https://github.com/<user>/ivan-skill.git@v2.0.0
```

## Code Style Guidelines

- **Shell scripts**: Use `#!/usr/bin/env bash` and `set -euo pipefail`. Read JSON from `stdin` and echo JSON to `stdout`.
- **SKILL.md frontmatter**: Keep `name`, `description`, `type: flow` (for `ivan` only), and `compatibility` fields current. The `description` field drives auto-activation matching, so it must explicitly mention "ticket" or "issue" to avoid false triggers.
- **Skill naming**: Use lowercase letters, digits, and hyphens only. Name the skill folder exactly after the skill `name`.
- **Commits**: The spec recommends conventional commits (e.g., `feat(issue-N): title`, `docs(issue-N): add functional spec`).

## Security Considerations

- The `plugin.json` tools invoke shell scripts that run `git` and `gh` commands. Do not pass unsanitized user input directly into shell commands.
- MCP server tokens (`GITHUB_PERSONAL_ACCESS_TOKEN`, `JIRA_API_TOKEN`) are injected via environment variables at the MCP server level, not stored inside this repository.
- The `config.json` mentioned in the spec is a template only; real credentials should never be committed.
