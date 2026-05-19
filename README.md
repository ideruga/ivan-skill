# Ivan — Full Development Cycle Skill for Kimi Code

Ivan is a [Kimi Code CLI](https://moonshotai.github.io/kimi-cli/) **multi-skill plugin** that automates the complete software development lifecycle: reading tickets, writing specs and plans, implementing via subagents, and opening PRs.

The main `ivan` skill is a thin flow orchestrator. Each major phase is a dedicated sub-skill that can be invoked independently or through the flow.

## What It Does

1. **Read Ticket** — Fetches a GitHub issue or Jira ticket via MCP (`read-github-issue` / `read-jira-ticket`).
2. **Branch Setup** — Creates an idempotent feature branch (`branch-management-start`).
3. **Functional Spec** — Writes a detailed spec document and commits it (`create-functional-spec`).
4. **Implementation Plan** — Breaks work into 2–5 minute tasks with exact file paths and tests (`create-implementation-plan`).
5. **Implementation** — Dispatches isolated subagents per task; retries once on failure (`implement-plan-item`).
6. **Review** — Checks spec compliance, code quality, and test coverage (`code-review`).
7. **Commit + PR** — Commits with conventional commits and opens a draft PR (`branch-management-end`).

Human checkpoints exist after phases 1, 3, 4, and 7 (`grill-me`).

## Prerequisites

- Git and [GitHub CLI (`gh`)](https://cli.github.com/) authenticated
- Git Bash (Windows) or any POSIX shell (macOS/Linux)
- GitHub MCP server added to Kimi Code (`kimi mcp add ...`)
- Optional: Jira MCP server for Jira ticket support

## Installation

### From Git URL (recommended)

```bash
kimi plugin install https://github.com/ideruga/ivan-skill.git
```

### From local clone

```bash
git clone https://github.com/ideruga/ivan-skill.git
cd ivan-skill
kimi plugin install .
```

## Usage

```bash
# Run the full flow
/flow:ivan implement github issue 42 in my-project

# Jira ticket
/flow:ivan implement PROJ-123 in my-project

# Invoke individual skills directly
/skill:read-github-issue issue 42 in my-project
/skill:create-functional-spec
/skill:code-review
```

## Repository Structure

```
├── plugin.json                          # Plugin tool declarations
├── scripts/
│   ├── create_branch.sh                 # Idempotent branch creation
│   └── open_pr.sh                       # Draft PR creation
├── ivan/
│   └── SKILL.md                         # Flow orchestrator (metadata + Mermaid)
├── read-github-issue/
│   └── SKILL.md                         # Phase 1a: GitHub issue reader
├── read-jira-ticket/
│   └── SKILL.md                         # Phase 1b: Jira ticket reader
├── branch-management-start/
│   └── SKILL.md                         # Phase 2: Branch creation
├── create-functional-spec/
│   ├── SKILL.md                         # Phase 3: Spec writer
│   └── references/
│       └── spec-template.md
├── create-implementation-plan/
│   ├── SKILL.md                         # Phase 4: Plan writer
│   └── references/
│       └── plan-template.md
├── implement-plan-item/
│   └── SKILL.md                         # Phase 5: Task implementer
├── code-review/
│   └── SKILL.md                         # Phase 6: Code reviewer
├── branch-management-end/
│   ├── SKILL.md                         # Phase 7: PR opener
│   └── references/
│       └── pr-body-template.md
└── grill-me/
    └── SKILL.md                         # Human checkpoint skill
```

## License

MIT
