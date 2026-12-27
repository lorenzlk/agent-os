#!/usr/bin/env bash
# init-agents.sh -- scaffold a project with portable AI-agent continuity files.
# Idempotent: never overwrites an existing file.
#
# Usage:
#   ./scripts/init-agents.sh                 # scaffold the current directory
#   ./scripts/init-agents.sh /path/dir       # scaffold a target directory
#   ./scripts/init-agents.sh --code /path    # include AGENTS.code.md

set -euo pipefail

CODE=0
TARGET="."
for arg in "$@"; do
  case "${arg}" in
    --code) CODE=1 ;;
    -h|--help)
      sed -n '2,8p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *) TARGET="${arg}" ;;
  esac
done
mkdir -p "${TARGET}"
cd "${TARGET}"

write_if_absent() {
  if [ -e "$1" ]; then echo "skip  $1 (exists)"; cat >/dev/null; else cat >"$1"; echo "wrote $1"; fi
}

write_if_absent "AGENTS.md" <<'EOF'
# AGENTS.md -- Project Operating Contract

## Scope

These instructions apply throughout this repository. Follow explicit user
instructions first when they intentionally change the requested scope or
behavior.

For any task that reads or changes code, configuration, tests, build tooling, or
deployment behavior, read and follow `AGENTS.code.md` before acting.

## Project context

Before substantial work:

1. Read `PROJECT.md` for stable project purpose, scope, and constraints.
2. Read `memory-bank/activeContext.md` for current priorities and decisions.
3. Read other `memory-bank/` files only when relevant to the task.

Do not load every context file mechanically for trivial tasks. Treat repository
code, configuration, and verified live state as more authoritative than stale
documentation or memory.

## Working principles

- Inspect relevant context and existing patterns before changing the system.
- Prefer the smallest coherent change that fully solves the request.
- Preserve existing behavior outside the requested scope.
- Avoid unrelated cleanup, speculative abstractions, and broad rewrites.
- Protect unrelated user changes already present in the working tree.
- State consequential assumptions when available context does not resolve them.
- Ask before destructive, irreversible, externally visible, or architecturally
  significant actions unless the user already authorized them. When asking,
  present structured choices with explicit tradeoffs and a recommended default.
- Keep delegated subtasks and subagents small and focused (3-10 steps max with a
  singular verification goal). Never spawn open-ended delegations.
- Zero implicit trust for skills & tools: run SkillSpector security scanning
  (`skillspector scan <path>` or `./scripts/scan-skills.sh`) before installing,
  deploying, or executing external skills, extensions, or MCP tools.
- Grounding in truth & deployment integrity: never assert or report that a
  feature, route, or tool is "live", "deployed", or at a production URL without
  verifying it via live network telemetry (`curl -i <url>`) or inspecting active
  container revisions. Local code in a working tree is never production. Never
  allow simulations, synthetic test fixtures, or modeled estimates to masquerade
  as live telemetry. Always tag claims explicitly: `[LIVE OBSERVED / TELEMETRY]`,
  `[VERIFIED CORPUS]`, or `[SIMULATION / DEMO SCENARIO]`.

## Memory continuity

Maintaining project memory is part of completing the task. Do not wait for the
user to request a memory update.

### Dual optimization (agentic & human)

The memory bank must serve agents and humans simultaneously:
- Use standard semantic tags on bullet entries: `[active]`, `[done]`, `[blocked]`,
  `[decision]`, `[invariant]`, `[risk]`.
- Keep `activeContext.md` under 40-50 lines. Migrate completed items to
  `progress.md`; prune obsolete notes.
- Keep facts in discrete 1-3 line bullet entries or compact tables for clean
  agent tool edits.
- Phased startup read order: `PROJECT.md` + `memory-bank/activeContext.md` first.
  Load other memory files only on demand.

### Before completion

Always perform a memory checkpoint. Update the memory bank in the same change
when the task establishes or changes durable project knowledge.

Route information according to its purpose:

- `activeContext.md`: current focus, recent decisions, blockers, and next steps
- `progress.md`: completed milestones, known issues, and meaningful outcomes
- `systemPatterns.md`: established architecture, conventions, and service
  boundaries
- `techContext.md`: confirmed stack, tooling, commands, environments, and
  integrations

Treat `PROJECT.md` as the canonical source for stable project facts. Do not
duplicate those facts in the memory bank.

### Memory update rules

- Record verified facts, decisions, constraints, and meaningful state changes.
- Update or replace stale entries instead of appending contradictory information.
- Remove information proven incorrect or no longer applicable.
- Keep entries concise and useful to an agent starting without conversation
  history.
- Do not record temporary debugging details, speculative conclusions, routine
  file edits, or conversation summaries.
- Do not change `PROJECT.md` unless the project's stable purpose, scope, users,
  requirements, or constraints changed.
- If the task produced no durable knowledge or state change, leave memory files
  unchanged.
- Never claim memory was updated unless the files were actually changed.

## Completion

Before reporting completion:

1. Review the work for regressions, edge cases, accidental scope expansion, and
   unnecessary complexity.
2. Run verification appropriate to the task's risk.
3. Perform the memory checkpoint described above (mandatory: update
   `memory-bank/activeContext.md` or `progress.md` before filing PR).
4. Deliver code via Pull Request (`git push -u origin HEAD && gh pr create --base main`).
   Never push directly to `main`.
5. Lead the handoff with the outcome, then state material tradeoffs, verification,
   and remaining risks or blockers.
6. Mention memory files that changed. If no memory update was warranted, no
   separate explanation is required.
EOF

if [ "${CODE}" -eq 1 ]; then
  write_if_absent "AGENTS.code.md" <<'EOF'
# AGENTS.code.md -- Code Repository Rules

These rules apply to tasks involving code, configuration, tests, build tooling,
or deployment behavior.

## Before changing code

- Inspect the relevant implementation, neighboring files, and existing tests.
- Determine whether the requested behavior or a reusable implementation already
  exists.
- Trace the affected flow far enough to understand its inputs, outputs, and
  consumers.
- Follow established repository conventions unless the task explicitly requires
  changing them.

## Making changes

- Keep changes scoped, intentional, and reversible.
- Prefer existing utilities, then platform-native functionality, before adding a
  dependency.
- Do not add or upgrade dependencies without explaining the need and likely
  impact.
- Zero implicit trust for skills & tools: audit any third-party agent skills,
  extensions, or MCP tools with SkillSpector before integration.
- Global skill routing: load the matching skill (`.agents/skills/` in-repo first, then `~/.gemini/config/skills/`) before specialized work:
  - Frontend & UI polish: `design-taste-frontend`, `emil-design-eng`, `web-design-guidelines`, `mobile-native`, `break-ui`
  - Motion & interactions: `animate`, `find-animation-opportunities`, `hairline-create`, `hairline-adopt`
  - Human-facing docs, guides & UI copy: `google-docs-style`
  - Machine/agent-parsed schemas, prompts & errors: `asd-ste100`
- Do not change architecture, public interfaces, persistence formats, or
  deployment assumptions without explicit authorization or a requirement that
  clearly demands it.

## Debugging and verification

- Compact errors: isolate the actionable failure signature (file, line, error
  message); avoid dumping full logs or raw stack traces into working context.
- Cap autonomous fix attempts at 3 retries on the same issue. If unresolved after
  3 attempts, stop to summarize tested hypotheses and escalate with structured choices.
- Run the narrowest relevant checks while developing.
- Before completion, run the applicable tests, linting, type checks, or build
  commands documented in `memory-bank/techContext.md`.
- Report exactly what was verified and disclose checks that could not be
  completed.
- Classify unresolved review findings as:
  - P1: correctness, security, data loss, or blocking failure
  - P2: meaningful reliability or maintainability issue
  - P3: optional improvement

## Git and PR protocol

- Never work on arbitrary or stale branches. Always verify `git status`, sync
  latest `main` (`git checkout main && git pull origin main`), and cut a fresh
  branch: `git checkout -b agent/<tool>/<short-task>`.
- Memory bank delivery gate: update `memory-bank/activeContext.md` (and `progress.md`
  for completed milestones) before opening a PR. Never file a PR with stale memory context.
- Deliver work via Pull Request (`git push -u origin HEAD && gh pr create --base main`).
  Do not push directly to `main`.
- Do not discard, overwrite, commit, push, deploy, publish, or otherwise expose
  work unless the request authorizes that action.
- Never remove Git lock files broadly. First determine whether another Git
  process is active and identify the exact stale lock.
- Prefer non-destructive, reversible operations.
EOF
fi

write_if_absent "PROJECT.md" <<'EOF'
# Project

## Purpose
What this project does and why it exists.

## Target Users
Primary users and operational beneficiaries.

## Goals & Outcomes
Core outcomes this project must produce.

## Scope Boundaries
- **In Scope**: Core capabilities to implement.
- **Out of Scope**: Explicit non-goals.

## Invariants & Core Requirements
- [invariant] Critical constraints that must not be broken.

## Success Criteria
Observable conditions that define completion.
EOF

mkdir -p memory-bank
write_if_absent "memory-bank/activeContext.md" <<'EOF'
# Active Context

## Current Focus
- [active] Initial project setup and environment verification

## Recent Decisions
- [decision] Initialized project with canonical agent scaffolding

## Constraints & Blockers
- [none]

## Next Steps
1. [active] Verify stack and dependencies
2. Define core capabilities in PROJECT.md
EOF

write_if_absent "memory-bank/progress.md" <<'EOF'
# Progress

## Completed
- [done] Initial project scaffold created

## In Progress
- [active] Initial setup and configuration

## Known Issues
- [none]

## Open Questions
- [none]
EOF

write_if_absent "memory-bank/systemPatterns.md" <<'EOF'
# System Patterns

## Architecture
- Component layout, boundaries, and primary execution flow.

## Repository Structure
- Directory layout and module responsibilities.

## Design Conventions
- Implementation, naming, and error-handling patterns.

## Integrations & Boundaries
- External dependencies, services, and runtime interfaces.
EOF

write_if_absent "memory-bank/techContext.md" <<'EOF'
# Technical Context

## Stack & Runtimes
- Languages:
- Runtimes & Frameworks:
- Core Libraries:

## Development Commands
| Task | Command |
|------|---------|
| Setup | |
| Test | |
| Lint / Check | |
| Run / Dev | |

## Environments & Configuration
- Required environment variable names (never values):
- Deployment targets:
EOF

mkdir -p .github
write_if_absent ".github/pull_request_template.md" <<'EOF'
## Summary
<!-- Brief explanation of what changed and why -->

## Key Changes
- 

## Verification
- [ ] Automated/manual checks run: 

## Memory Bank Gate
- [ ] Memory bank updated (`memory-bank/activeContext.md` or `progress.md`)
- [ ] Durable cross-project facts promoted to `~/.claude/memory/` (or N/A)
EOF

echo "init-agents: done in $(pwd)"
