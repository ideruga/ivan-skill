# Ivan — Full Development Cycle Skill for Kimi Code

Ivan is a [Kimi Code CLI](https://moonshotai.github.io/kimi-cli/) plugin and flow skill that automates the complete software development lifecycle: reading tickets, writing specs and plans, implementing via subagents, and opening PRs.

## What It Does

1. **Read Ticket** — Fetches a GitHub issue or Jira ticket via MCP.
2. **Branch Setup** — Creates an idempotent feature branch (`ivan/issue-N-slug`).
3. **Functional Spec** — Writes a detailed spec document and commits it.
4. **Implementation Plan** — Breaks work into 2–5 minute tasks with exact file paths and tests.
5. **Implementation** — Dispatches isolated subagents per task; retries once on failure.
6. **Review** — Checks spec compliance, code quality, and test coverage.
7. **Commit + PR** — Commits with conventional commits and opens a draft PR.

Human checkpoints exist after phases 1, 3, 4, and 7.

## Prerequisites

- Git and [GitHub CLI (`gh`)](https://cli.github.com/) authenticated
- Git Bash (Windows) or any POSIX shell (macOS/Linux)
- GitHub MCP server added to Kimi Code (`kimi mcp add ...`)
- Optional: Jira MCP server for Jira ticket support

## Installation

### From Git URL (recommended)

```bash
kimi plugin install https://github.com/<your-username>/ivan-skill.git
```

### From local clone

```bash
git clone https://github.com/<your-username>/ivan-skill.git
cd ivan-skill
kimi plugin install .
```

### Skill-only (no plugin tools)

Copy `SKILL.md` to your skills directory for use with Claude Code, Codex CLI, or Kiro:

```bash
mkdir -p ~/.config/agents/skills/ivan
cp SKILL.md ~/.config/agents/skills/ivan/SKILL.md
```

## Usage

```bash
# Run the full flow
/flow:ivan implement github issue 42 in my-project

# Jira ticket
/flow:ivan implement PROJ-123 in my-project

# Load as a standard skill (manual step-by-step)
/skill:ivan implement github issue 42 in my-project
```

## Repository Structure

```
├── plugin.json              # Plugin tool declarations
├── SKILL.md                 # Flow skill with Mermaid diagram
├── scripts/
│   ├── create_branch.sh     # Idempotent branch creation
│   └── open_pr.sh           # Draft PR creation
└── references/
    ├── phase-details.md     # Detailed subagent prompts
    ├── spec-template.md     # Functional spec template
    ├── plan-template.md     # Implementation plan template
    └── pr-body-template.md  # PR description template
```

## License

MIT
