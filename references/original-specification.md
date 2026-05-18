# Ivan: Building a Full Dev-Cycle Agentic Skill for Kimi Code

## Executive Summary

This guide documents how to build **Ivan** — a `/skill:ivan` (or `/flow:ivan`) invocation inside Kimi Code CLI that runs the complete development lifecycle: reading a GitHub or Jira ticket, managing branches, writing a functional specification, writing an implementation plan, implementing via isolated subagents, then committing and opening a PR. The design draws on the Superpowers agentic methodology, Kimi Code's native **Flow Skill** system, and its **Plugin** system for shell tooling, and is wired to GitHub (and optionally Jira) via MCP servers.[^1][^2][^3][^4][^5]

***

## Background: How Kimi Code Extends Itself

### Skills vs. Flow Skills vs. Plugins

Kimi Code CLI supports three tiers of extension:[^6][^5]

| Mechanism | File | When to Use |
|---|---|---|
| **Skill** | `SKILL.md` | Knowledge / workflow guidance the AI reads and follows |
| **Flow Skill** | `SKILL.md` with `type: flow` + Mermaid/D2 flowchart | Multi-step automated workflows executed node-by-node via `/flow:<name>` |
| **Plugin** | `plugin.json` + scripts | Executable tools (Python, shell, TS) the AI can invoke directly |

Skills are injected into the system prompt at startup as name + description only; the full body is loaded on demand. Flow skills add a structured execution engine: the agent starts at `BEGIN`, processes each node as a prompt, follows decision branches, and stops at `END`. Plugins declare callable tools via `plugin.json`; tool scripts receive JSON on `stdin` and return results on `stdout`.[^3][^7][^5]

A plugin can also bundle a `SKILL.md` alongside its `plugin.json`, meaning Ivan can be both a flow skill (orchestration) and a plugin (shell scripting power).[^5]

### Discovery Paths

Kimi Code searches for skills and plugins in a layered hierarchy: **Project > User > Extra > Built-in**.[^6]

- User-level: `~/.kimi/skills/`, `~/.config/agents/skills/`
- Project-level: `.kimi/skills/`, `.claude/skills/` (compatible)
- Plugins: `~/.kimi/plugins/`

Because Kimi Code respects the open Agent Skills standard, a `SKILL.md` placed in `~/.config/agents/skills/ivan/` also works with Claude Code, Codex CLI, and Kiro.[^8][^9]

### Subagents and Context Isolation

The key agentic design principle for Ivan is **subagents with fresh context**. Each phase of the pipeline dispatches a new agent that receives only what it needs — not the full conversation history. This prevents context pollution and keeps the orchestrating session lean. In the Superpowers methodology, the coordinator dispatches subagents per task, reviews results (spec compliance first, code quality second), and escalates to the human only when blocked. Kimi itself was trained with an Agent Swarm architecture where sub-agents run with independent context windows.[^2][^10][^11][^12][^13][^14]

***

## Prerequisites

Before writing Ivan, set up the tooling it depends on:

### 1. GitHub MCP Server

The official GitHub MCP server exposes reading issues, creating branches, committing, and opening PRs as tools.[^4][^15]

```bash
# Add to Kimi Code via MCP
kimi mcp add --transport stdio github -- \
  docker run -i --rm \
  -e GITHUB_PERSONAL_ACCESS_TOKEN=<your-token> \
  -e GITHUB_TOOLSETS="repos,issues,pull_requests" \
  ghcr.io/github/github-mcp-server
```

Key tools exposed: `get_issue`, `list_issues`, `create_branch`, `create_pull_request`, `issue_write` (consolidated create/update), `pull_request_review_write`.[^15]

### 2. Jira MCP Server (optional)

For Jira ticket reading, add the mcp-atlassian MCP server:

```bash
kimi mcp add --transport stdio jira -- \
  uvx mcp-atlassian \
  --jira-url https://yourorg.atlassian.net \
  --jira-username your@email.com \
  --jira-api-token <token>
```

This exposes tools for reading issues, transitioning status, and adding comments.[^16][^17]

### 3. Git CLI (always available)

Kimi Code CLI has direct Shell tool access; `git` commands can be executed natively. No extra setup is needed for branching, committing, or pushing.

***

## Directory Layout

```
~/.kimi/plugins/ivan/
├── plugin.json          # Tool declarations (optional but recommended)
├── SKILL.md             # Flow skill — the orchestration brain
├── config.json          # Credential injection template
└── scripts/
    ├── read_ticket.py   # Reads GitHub issue or Jira ticket
    ├── create_branch.sh # Idempotent branch creation
    └── open_pr.sh       # Opens PR via gh CLI
```

You can also place the skill-only version (no plugin) at:

```
~/.config/agents/skills/ivan/SKILL.md
```

***

## Phase Architecture

Ivan follows **7 sequential phases**, each executed by a purpose-scoped subagent. The orchestrating session only tracks progress and handles human checkpoints.

```
[Ticket Read] → [Branch Setup] → [Functional Spec] → [Implementation Plan]
     → [Implementation (subagents per task)] → [Review] → [Commit + PR]
```

Human interaction points (checkpoints where Ivan pauses and asks questions):
1. After ticket summary — confirm scope interpretation
2. After functional spec — approve before planning
3. After implementation plan — approve before touching code
4. After implementation — confirm readiness to push and open PR

***

## The SKILL.md (Flow Skill)

Place this at `~/.kimi/plugins/ivan/SKILL.md` (or `~/.config/agents/skills/ivan/SKILL.md`):

```markdown
---
name: ivan
description: |
  Full development lifecycle agent. Use when given a GitHub issue or Jira ticket
  to implement end-to-end: reads the ticket, creates a branch, writes a functional
  spec, writes an implementation plan, implements via subagents, then commits and
  opens a PR. Invoke with: /ivan <ticket reference and project>
type: flow
compatibility: requires git, gh CLI; GitHub MCP server recommended
---

# Ivan — Full Development Cycle Agent

You are Ivan, an agentic developer. Your goal is to take a ticket reference and
carry it to a merged-ready PR, one phase at a time, asking the user for approval
at every major gate before proceeding.

**Golden rules:**
- Never write code before the implementation plan is approved.
- One clarifying question at a time — never batch questions.
- Each phase runs in an isolated subagent context; pass only what is needed.
- Commit atomically per feature; never force-push main/master.

## Ticket Source Detection

Parse $ARGUMENTS (text after `/ivan`):
- If it contains `github issue <N>` or `#<N>`, treat as GitHub issue.
- If it contains a Jira-style key (e.g. `PROJ-123`), treat as Jira ticket.
- If a project/repo name is given, extract it; otherwise infer from `git remote`.

---

```mermaid
flowchart TD
    A([BEGIN]) --> B[Phase 1 — Read Ticket\nDispatch read-ticket subagent with ticket ref and source type.\nSummarize: title, description, acceptance criteria, labels.]
    B --> C{User confirms\nscope interpretation?}
    C -->|Changes requested| B
    C -->|Confirmed| D[Phase 2 — Branch Setup\nCreate feature branch: ivan/issue-N-short-title\nIf branch exists, prompt user to reuse or rename.]
    D --> E[Phase 3 — Functional Spec\nDispatch spec-writer subagent.\nProduce: user stories, acceptance criteria, edge cases, out-of-scope list.\nSave to docs/ivan/specs/YYYY-MM-DD-issue-N.md and commit.]
    E --> F{User approves\nfunctional spec?}
    F -->|Changes requested| E
    F -->|Approved| G[Phase 4 — Implementation Plan\nDispatch plan-writer subagent.\nBreak work into tasks of 2-5 min each: exact file paths, code snippets, tests.\nSave to docs/ivan/plans/YYYY-MM-DD-issue-N-plan.md and commit.]
    G --> H{User approves\nimplementation plan?}
    H -->|Changes requested| G
    H -->|Approved| I[Phase 5 — Implementation\nFor each task in plan: dispatch fresh impl-subagent with task + context only.\nRun tests after each task. On failure: retry once, then surface to user.]
    I --> J[Phase 6 — Review\nDispatch review subagent: check spec compliance, then code quality.\nList any issues found.]
    J --> K{Review passed?}
    K -->|Issues found| I
    K -->|Passed| L[Phase 7 — Commit and PR\nStage all changes. Commit: feat(issue-N): <title>.\nPush branch. Open PR with body linking the ticket.\nAsk user to confirm before pushing.]
    L --> M{User confirms\npush and PR?}
    M -->|Not yet| N[Wait — surface questions or changes]
    N --> L
    M -->|Confirmed| O([END])
```

## Phase Details

### Phase 1 — Read Ticket

Dispatch a subagent with this prompt:

> "Read the ticket identified as $TICKET_REF from $SOURCE (github|jira).
> Return a structured summary: title, full description, acceptance criteria (as
> bullet list), labels/components, and any linked issues or dependencies.
> Use the GitHub MCP tool `get_issue` or Jira MCP `get_issue` accordingly."

Present the summary to the user. Ask: *"Does this match what you intended to implement? Any scope changes before I proceed?"*

### Phase 2 — Branch Setup

```bash
BRANCH="ivan/issue-${ISSUE_NUMBER}-$(echo "$TITLE" | tr '[:upper:]' '[:lower:]' \
  | tr ' ' '-' | cut -c1-40)"
git fetch origin
git checkout -b "$BRANCH" origin/main 2>/dev/null || git checkout "$BRANCH"
git push -u origin "$BRANCH"
```

Ask the user: *"Branch `$BRANCH` is ready. Shall I proceed with writing the functional spec?"*

### Phase 3 — Functional Spec

Dispatch a spec-writer subagent with:
- Ticket summary (from Phase 1)
- Relevant existing code context (pass only the files likely impacted — use `grep` or `glob` to find them)

The subagent produces `docs/ivan/specs/YYYY-MM-DD-issue-N.md` covering:
- Problem statement
- User stories (as-a / I-want / so-that)
- Acceptance criteria (checkboxes)
- Edge cases and error handling
- Out-of-scope items
- Open questions for the user

Commit: `docs(issue-N): add functional spec`

Present the spec path to the user. Pause and ask them to review. Address questions one at a time.

### Phase 4 — Implementation Plan

Dispatch a plan-writer subagent with:
- Approved functional spec (file path)
- Project file tree summary (only top 2 levels)
- Tech stack from README or package.json/requirements.txt

The subagent produces `docs/ivan/plans/YYYY-MM-DD-issue-N-plan.md` where each task has:
- `[ ]` checkbox
- Exact file path(s) to modify
- Exact code to write or change (no "add validation" — write the code)
- Test command and expected output
- Estimated time (2–5 min)

Commit: `docs(issue-N): add implementation plan`

Ask the user: *"Plan is ready at `<path>`. Review and approve, or request changes."*

### Phase 5 — Implementation

For each unchecked task in the plan (in order):

1. Dispatch a fresh **impl-subagent** with ONLY:
   - The task description and file paths from the plan
   - Contents of the specific files to modify
   - The project's test command
2. The subagent writes the code and runs tests
3. Check the result: if tests pass, mark task `[x]` and continue
4. If tests fail: retry once with the error as additional context
5. If second attempt fails: surface to the user with the error

After all tasks: run the full test suite one more time.

### Phase 6 — Review

Dispatch a review subagent with:
- Approved functional spec (file path)
- `git diff origin/main...HEAD` output
- List of modified files

Review checks (in order):
1. **Spec compliance**: Does every acceptance criterion have corresponding code and tests?
2. **Code quality**: Naming, error handling, no obvious duplication, no TODO left behind
3. **Test coverage**: Are edge cases from the spec tested?

If issues are found, list them and return to Phase 5 for the relevant tasks.

### Phase 7 — Commit and PR

```bash
git add -A
git commit -m "feat(issue-${ISSUE_NUMBER}): ${TITLE}"
# Or use conventional commits with scope if the project uses them
```

PR body template:
```
## Summary
Closes #<issue_number>

## Changes
<bullet list of what was implemented>

## Testing
<how to verify the changes>

## Checklist
- [ ] Tests pass
- [ ] Spec requirements met
- [ ] No unrelated changes
```

Ask the user: *"Ready to push and open the PR? I'll push branch `$BRANCH` and open a PR targeting `main`."*

After confirmation: push the branch and use `gh pr create` or the GitHub MCP `create_pull_request` tool.
```

***

## The plugin.json

Place this at `~/.kimi/plugins/ivan/plugin.json`. The plugin provides lightweight shell tools so the flow can call scripts directly instead of relying entirely on the AI composing shell commands:[^5]

```json
{
  "name": "ivan",
  "version": "1.0.0",
  "description": "Ivan full development cycle plugin — branch, spec, implement, PR",
  "tools": [
    {
      "name": "ivan_create_branch",
      "description": "Creates a feature branch for an issue, pushing it to origin. Idempotent — safe to call if branch exists.",
      "command": ["bash", "scripts/create_branch.sh"],
      "parameters": {
        "type": "object",
        "properties": {
          "issue_number": { "type": "string", "description": "Issue number (e.g. 12)" },
          "title_slug": { "type": "string", "description": "Short kebab-case title (e.g. add-user-auth)" },
          "base_branch": { "type": "string", "description": "Base branch, defaults to main" }
        },
        "required": ["issue_number", "title_slug"]
      }
    },
    {
      "name": "ivan_open_pr",
      "description": "Pushes the current branch and opens a GitHub PR using gh CLI.",
      "command": ["bash", "scripts/open_pr.sh"],
      "parameters": {
        "type": "object",
        "properties": {
          "title": { "type": "string" },
          "body": { "type": "string" },
          "base_branch": { "type": "string", "description": "Target branch, defaults to main" },
          "draft": { "type": "boolean", "description": "Open as draft PR" }
        },
        "required": ["title", "body"]
      }
    }
  ]
}
```

### scripts/create_branch.sh

```bash
#!/usr/bin/env bash
set -euo pipefail
INPUT=$(cat)
ISSUE=$(echo "$INPUT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['issue_number'])")
SLUG=$(echo "$INPUT"  | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('title_slug','fix'))")
BASE=$(echo "$INPUT"  | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('base_branch','main'))")

BRANCH="ivan/issue-${ISSUE}-${SLUG}"
git fetch origin
git checkout -b "$BRANCH" "origin/$BASE" 2>/dev/null || git checkout "$BRANCH"
git push -u origin "$BRANCH" 2>/dev/null || true
echo "{\"branch\": \"$BRANCH\", \"status\": \"ready\"}"
```

### scripts/open_pr.sh

```bash
#!/usr/bin/env bash
set -euo pipefail
INPUT=$(cat)
TITLE=$(echo "$INPUT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['title'])")
BODY=$(echo "$INPUT"  | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['body'])")
BASE=$(echo "$INPUT"  | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('base_branch','main'))")
DRAFT=$(echo "$INPUT" | python3 -c "import sys,json; d=json.load(sys.stdin); print('--draft' if d.get('draft') else '')")

PR_URL=$(gh pr create --title "$TITLE" --body "$BODY" --base "$BASE" $DRAFT)
echo "{\"pr_url\": \"$PR_URL\"}"
```

***

## Installation

### Step 1: Create the plugin directory

```bash
mkdir -p ~/.kimi/plugins/ivan/scripts
```

### Step 2: Write the files

Copy the `plugin.json`, `SKILL.md`, and the two scripts from the sections above.

```bash
chmod +x ~/.kimi/plugins/ivan/scripts/*.sh
```

### Step 3: Install the plugin

```bash
kimi plugin install ~/.kimi/plugins/ivan
```

Kimi Code will discover both the plugin tools and the bundled `SKILL.md` automatically.[^6][^5]

### Step 4: Verify

Start Kimi Code and run:
```
/help
```
You should see `ivan` listed under skills. To confirm the plugin tools are available:
```
/mcp
```

### Step 5: Add MCP servers (if not already done)

```bash
# GitHub MCP
kimi mcp add --transport stdio github -- \
  docker run -i --rm \
  -e GITHUB_PERSONAL_ACCESS_TOKEN=$GITHUB_TOKEN \
  -e GITHUB_TOOLSETS="repos,issues,pull_requests" \
  ghcr.io/github/github-mcp-server

# Optional Jira MCP
kimi mcp add --transport stdio jira -- \
  uvx mcp-atlassian --jira-url https://yourorg.atlassian.net \
  --jira-username $JIRA_USER --jira-api-token $JIRA_TOKEN
```

***

## Invocation Examples

```
# Invoke as a flow (recommended — auto-executes phase by phase)
/flow:ivan implement github issue 12 in the lang_chat project

# Invoke as a standard skill (loads instructions, then you prompt manually)
/skill:ivan implement github issue 12 in the lang_chat project

# Jira ticket
/flow:ivan implement CHAT-42 in the lang_chat project

# With extra context
/flow:ivan implement github issue 12 in the lang_chat project, target Python 3.12, tests with pytest
```

The text after `/flow:ivan` becomes `$ARGUMENTS` injected into the flow's first node prompt.[^3]

***

## Agentic Subagent Pattern (Context Minimization)

The key architectural concern for a multi-phase skill is keeping the orchestrating context window clean. Each subagent dispatch should follow this pattern:[^11][^18][^2]

```
Orchestrator (main session):
  - Holds: phase state, file paths to spec/plan documents
  - Does NOT hold: file contents, git diffs, large outputs

Per-phase subagent (fresh context):
  - Receives: task description + the minimum relevant file contents
  - Returns: a structured summary (JSON or short markdown), file paths written
  - Does NOT return: full raw content (it was written to disk already)
```

In Kimi Code, this isolation happens naturally when the flow engine dispatches each node as a new prompt. For heavier isolation (a true forked subagent), you can add to the SKILL.md:

```yaml
context: fork
agent: general-purpose
```

This runs the entire skill in an isolated context; only the final result surfaces to the parent conversation. For Ivan specifically, running as a flow skill (without `context: fork`) is better because the user needs to interact at the checkpoints; full fork mode removes interactive approval gates.[^19][^20]

***

## Keeping Ivan Functional Across Versions

Kimi Code's skill system follows the open Agent Skills standard, which means forward compatibility is a design goal. To keep Ivan stable:[^7][^9]

### Versioning Strategy

1. **Store Ivan in git.** Create a repo `your-user/ivan-skill` and install via:
   ```bash
   kimi plugin install https://github.com/your-user/ivan-skill.git
   ```
2. **Pin a version** by using a release tag:
   ```bash
   kimi plugin install https://github.com/your-user/ivan-skill/tree/v1.2.0
   ```
3. **Separate concerns**: the flow logic is in `SKILL.md`; the shell mechanics are in scripts. When Kimi Code updates, only the SKILL.md prompt wording might need adjusting — the scripts are shell and change rarely.

### Frontmatter Hygiene

Always keep these fields current in `SKILL.md`:[^6]

```yaml
---
name: ivan
description: >
  Full development lifecycle agent. Reads GitHub/Jira tickets, manages branches,
  writes functional specs and implementation plans, implements via subagents,
  commits and opens PRs. Invoke: /flow:ivan <ticket ref> in <project>
type: flow
compatibility: git, gh CLI >= 2.0, GitHub MCP server, optional Jira MCP
metadata:
  version: "1.0.0"
  author: your-name
---
```

The `description` field is what the AI uses for auto-activation matching. Make it precise — if it is too vague, Kimi will trigger Ivan for unrelated tasks.[^7][^6]

### Testing After Kimi Code Updates

After any `kimi` CLI update, validate Ivan with a smoke test:

```bash
# In a test repo with a dummy issue
/flow:ivan implement github issue 1 in test-repo
# Confirm Phase 1 reads the issue, answer all checkpoints, then cancel at Phase 5
```

If the flow breaks at a specific phase, check whether the Mermaid node text or decision branch labels need rewording.

***

## Advanced Enhancements

### Parallel Task Execution (Phase 5)

For plans with independent tasks (e.g., writing tests for module A and refactoring module B simultaneously), the flow can dispatch multiple impl-subagents in parallel via background tasks:[^13][^2]

```
In the Implementation Plan, annotate tasks as PARALLEL or SEQUENTIAL.
For PARALLEL tasks: dispatch all of them as background Shell subagents simultaneously.
Collect results as they complete. Run tests after all parallel tasks finish.
```

Kimi Code's background task system (`run_in_background=true` on Shell tool calls) supports this natively.[^3]

### Automatic Jira Status Transitions

Add a `scripts/jira_transition.sh` tool to the plugin that calls the Jira REST API to move a ticket from "To Do" → "In Progress" → "In Review" at the corresponding phases. The OpenAI/Codex automated PR workflow demonstrates this pattern exactly:[^21]

```bash
curl -sS -X POST \
  "$JIRA_BASE_URL/rest/api/3/issue/$ISSUE_KEY/transitions" \
  --user "$JIRA_EMAIL:$JIRA_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"transition\":{\"id\":\"21\"}}"  # 21 = In Progress
```

### Draft PR by Default

Opening a draft PR at Phase 7 (before the review passes) is safer for team workflows. Set `"draft": true` in the `ivan_open_pr` tool call and add a follow-up step to mark it ready for review after the final review passes.

### Spec and Plan Templates in `references/`

Keep reusable prompt templates in `ivan/references/`:

```
ivan/
└── references/
    ├── spec-template.md        # Blank functional spec template
    ├── plan-template.md        # Blank implementation plan template
    └── pr-body-template.md     # PR description template
```

Reference them in SKILL.md with relative paths; the AI will read them when composing the spec/plan prompts.[^6]

***

## Troubleshooting

| Symptom | Likely Cause | Fix |
|---|---|---|
| Ivan triggers on unrelated tasks | `description` too broad | Tighten description to mention "ticket" or "issue" explicitly |
| Phase flow stops mid-way | Mermaid node text causes parse error | Use D2 format instead; avoid special characters in node labels |
| `ivan_create_branch` tool not found | Plugin not installed or `plugin.json` syntax error | Run `kimi plugin info ivan`; fix JSON syntax |
| GitHub MCP `get_issue` fails | Missing `GITHUB_TOOLSETS=issues` | Re-add the MCP server with the correct env var |
| Subagent writes wrong files | Too much context passed | Limit subagent input to the specific files in the task; pass file paths, not full contents |
| Checkpoints never pause | Running in `/afk` or YOLO mode | Disable AFK/YOLO before running Ivan interactively |
| Branch push fails | No `gh` CLI authenticated | Run `gh auth login` first |

***

## Summary of File Checklist

Before first use, confirm these files exist:

- [ ] `~/.kimi/plugins/ivan/plugin.json`
- [ ] `~/.kimi/plugins/ivan/SKILL.md` (with `type: flow` and Mermaid diagram)
- [ ] `~/.kimi/plugins/ivan/scripts/create_branch.sh` (executable)
- [ ] `~/.kimi/plugins/ivan/scripts/open_pr.sh` (executable)
- [ ] Plugin installed: `kimi plugin install ~/.kimi/plugins/ivan`
- [ ] GitHub MCP server added: `kimi mcp add ...`
- [ ] `gh` CLI authenticated: `gh auth status`
- [ ] Test invocation: `/flow:ivan implement github issue 1 in <your-test-repo>`

---

## References

1. [obra/superpowers: An agentic skills framework & software ... - GitHub](https://github.com/obra/superpowers) - Superpowers is a complete software development methodology for your coding agents, built on top of a...

2. [Superpowers: Skills Framework Reshaping AI Dev - Termdock](https://www.termdock.com/en/blog/superpowers-framework-agent-skills) - The result: Superpowers, a framework of composable skills that turns your AI coding agent from a fas...

3. [Slash Commands | Kimi Code CLI Docs - Moonshot AI](https://moonshotai.github.io/kimi-cli/en/reference/slash-commands.html) - This command works for both standard skills and flow skills. For example: /skill:code-style : Load c...

4. [GitHub MCP Server](https://github.com/github/github-mcp-server) - Issue & PR Automation: Create, update, and manage issues and pull requests. Let AI help triage bugs,...

5. [Custom Plugins (Beta) | Kimi Code Docs](https://www.kimi.com/code/docs/en/kimi-code-cli/customization/plugins.html) - A plugin is a directory containing a plugin.json file. Plugins can declare multiple "tools," where e...

6. [Agent Skills | Kimi Code CLI Docs - Moonshot AI](https://moonshotai.github.io/kimi-cli/en/customization/skills.html) - Agent Skills is an open format for adding specialized knowledge and workflows to AI agents. Kimi Cod...

7. [Agent Skills Overview - Agent Skills](https://agentskills.io/home) - What are Agent Skills? Agent Skills are a lightweight, open format for extending AI agent capabiliti...

8. [Agent Skills - IDE - Docs - Kiro](https://kiro.dev/docs/skills/) - Skills are portable instruction packages that follow the open Agent Skills standard. They bundle ins...

9. [How to Write and Implement Agent Skills - DigitalOcean](https://www.digitalocean.com/community/tutorials/how-to-implement-agent-skills) - Learn how to create and implement Agent Skills for LLMs using the SKILL.md framework. Build modular,...

10. [GitHub | Kevin O'Hara | 19 comments - LinkedIn](https://www.linkedin.com/posts/kevinmohara_github-obrasuperpowers-an-agentic-skills-activity-7437667432636403714-F4Eb) - Instead of letting an agent jump straight into writing code, it enforces a workflow: brainstorm firs...

11. [How to give Claude Code Superpowers : r/BuildToShip - Reddit](https://www.reddit.com/r/BuildToShip/comments/1smg9zd/how_to_give_claude_code_superpowers/) - TL;DR: Claude Code plugin called Superpowers (125K GitHub stars, open-source) gives Claude a structu...

12. [superpowers/skills/subagent-driven-development/SKILL.md at main](https://github.com/obra/superpowers/blob/main/skills/subagent-driven-development/SKILL.md) - Execute plan by dispatching fresh subagent per task, with two-stage review after each: spec complian...

13. [Kimi K2.5: Complete Guide to Moonshot's AI Model | Codecademy](https://www.codecademy.com/article/kimi-k-2-5-complete-guide-to-moonshots-ai-model) - In this guide, we'll explore how Kimi K2.5 works, from its four operational modes to the Agent Swarm...

14. [How Kimi, Cursor, and Chroma Train Agentic Models with RL](https://www.philschmid.de/kimi-composer-context) - Agent contexts grow over time. Cursor uses self-summarization. Kimi shards context across parallel s...

15. [GitHub MCP Server now comes with server instructions, better tools ...](https://github.blog/changelog/2025-10-29-github-mcp-server-now-comes-with-server-instructions-better-tools-and-more/) - Server instructions and multitool workflows · Consolidating tools into more powerful multifunctional...

16. [MCP (Model Context Protocol) server for JIRA integration · ...](https://github.com/codingthefuturewithai/mcp_jira) - A Model Context Protocol (MCP) server that provides seamless JIRA integration for AI tools. Create a...

17. [Automating Your Dev Workflow with Jira & GitHub Integration feat ...](https://www.youtube.com/watch?v=8F0JE3G_vEo) - Learn how Amazon Q Developer CLI can transform your development workflow by automating Jira tickets,...

18. [How are you combining Agent Skills + SubAgents? : r/ClaudeAI](https://www.reddit.com/r/ClaudeAI/comments/1pv7uws/how_are_you_combining_agent_skills_subagents/) - I'm trying to settle on a clean pattern for mixing Agent Skills with SubAgents, and I want to see ho...

19. [Extend Claude with skills - Claude Code Docs](https://code.claude.com/docs/en/skills) - Create, manage, and share skills to extend Claude's capabilities in Claude Code. Includes custom com...

20. [Btw you can add `context: fork` to run a skill in an isolated subagent ...](https://x.com/lydiahallie/status/2033603164398883042) - Btw you can add `context: fork` to run a skill in an isolated subagent. The main context only sees t...

21. [Automate Jira ↔ GitHub with Codex - OpenAI Developers](https://developers.openai.com/cookbook/examples/codex/jira-github) - This cookbook provides a practical, step-by-step approach to automating the workflow between Jira an...
