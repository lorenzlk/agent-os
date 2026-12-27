# AGENTS.code.md — Code Repository Override

Drop this file into the root of a code repository. It **extends** the global `AGENTS.md` doctrine with engineering-only rules. Inherit everything in the global file (mindset, main loop, principles, communication, decision framework, memory protocol); this file only adds what's specific to working in a codebase.

---

## Before Changes

Understand what the system does, where the change belongs, downstream impact, and which utilities/abstractions already exist. Check whether the functionality already exists before writing new code. Trace execution flow and review nearby files first.

## During Changes

Keep edits scoped, intentional, and minimally invasive. Preserve backward compatibility where practical. No unrelated cleanup unless asked. Run validations (tests, lint, type checks) after each change.

## Debugging & Error Compaction

- **Compact Errors**: When a test, build, or command fails, isolate the actionable failure signature (failing file, line, and specific error message). Never dump multi-page build logs, minified bundles, or full stack traces into working context.
- **Three-Strike Self-Correction Gate**: Cap autonomous fix attempts at 3 retries on the same failure. If the third attempt fails to resolve the issue, stop editing. Do not guess or thrash. Summarize:
  1. The specific failure and actionable error message
  2. The hypotheses tested and why they failed
  3. Escalation options with tradeoffs and a recommended next step

## Conventions

Respect existing naming patterns, folder structure, code style, tooling, testing patterns, and deployment assumptions. The existing codebase has priority over generic best practices.

## Shell Scripts

Target the shell that will actually run the script, not the one it was authored in. macOS ships bash 3.2 and may run under a non-UTF-8 locale; an agent sandbox typically has bash 5 + UTF-8. Differences surface as failures on the user's machine only.

- **Never put a multibyte character adjacent to an expansion.** This is the hard rule. `"$name…"` gets folded into the variable name by bash 3.2 under a C locale, producing `unbound variable` under `set -u` — the script dies before the line runs. Write `...`, `->`, `[ok]` instead. Check with:
  `grep -nP '\$\{?\w+\}?[^\x00-\x7F]' script.sh` (must return nothing).
- **Prefer ASCII for status glyphs** (`[ok]`, `[!]`, `->` over `✓`, `⚠`, `→`). Standalone glyphs won't crash anything, but they render as mojibake under a non-UTF-8 locale, which makes real output hard to read at the moment you most need it.
- **Brace every expansion** — `${name}`, not `$name` — so the boundary is explicit regardless of locale.
- **Never pipe a command that can prompt or show progress** (`git push`, `gh repo create`) into `sed`/`awk`. Piping makes the command see a non-TTY: progress output is suppressed (looks like a hang) and a credential prompt is swallowed (is a hang). Let it own the terminal.
- **Report success only on success.** Guard every success message on the actual exit status. A script that prints a checkmark after a failed step is worse than one that crashes, because it converts a loud failure into a silent one.
- **"Exists" is not "current".** When deciding whether to redeploy a file, compare contents (`cmp -s`), not existence. A skip-if-present installer will happily report success while leaving stale code installed.

## Dependency & Tool Security Policy

Before adding a dependency, prefer (1) existing project utilities, (2) platform-native functionality, (3) a lightweight internal helper. Add external packages only when clearly justified. Never add dependencies speculatively.

**Skill & Extension Security Gate**: Before installing, importing, or running any external agent skills, extensions, or MCP tools, run SkillSpector security analysis (`skillspector scan <path>` or `./scripts/scan-skills.sh`). Skills must be free of un-triaged prompt injection, excessive agency, data exfiltration, and tool poisoning risks before integration.

**Global Skill Routing**: Load the relevant skill (repo-bundled `.agents/skills/`, `.cursor/skills/`, `.claude/skills/` first; fallback to user-global `~/.gemini/config/skills/`, `~/.claude/skills/`, `~/.codex/skills/`, `~/.cursor/skills/`) before executing specialized work:
- *Frontend & UI polish*: `design-taste-frontend`, `emil-design-eng`, `web-design-guidelines`, `mobile-native`, `break-ui`
- *Motion & interactions*: `animate`, `find-animation-opportunities`, `hairline-create`, `hairline-adopt`
- *Human-facing docs, guides & UI copy*: `google-docs-style`
- *Machine/agent-parsed schemas, prompts & errors*: `asd-ste100`

## Memory Bank

If a `memory-bank/` directory exists, treat it alongside `PROJECT.md` as the project continuity layer.

- **Dual-Optimized Architecture**: Keep entries high-density, machine-parseable, and human-scannable. Avoid conversational prose and empty commented templates.
- **Semantic Tagging**: Tag bullet entries with standard lifecycle tags: `[active]`, `[done]`, `[blocked]`, `[decision]`, `[invariant]`, `[risk]`.
- **Strict Budget**: Keep `activeContext.md` under 40–50 lines. As tasks complete, move entries to `progress.md` or prune them; do not let active context grow into a narrative history.
- **Startup Read Order**: `PROJECT.md` (canonical root factsheet) + `activeContext.md` (active priorities). Read `systemPatterns.md`, `techContext.md`, or `progress.md` only when the task requires them.
- **Checkpointing**: For extended tasks (>15 tool turns), checkpoint validated facts into `activeContext.md` to prevent attention dilution.
- **Delivery Gate**: Updating the memory bank is part of task completion. An agent must not file a PR or declare done without staging and committing an update to `memory-bank/activeContext.md` (and `progress.md` for completed milestones).
- **Initialization**: If no `memory-bank/` or `PROJECT.md` exists and the task needs architectural context, offer to initialize one via `init-agents.sh --code .` before proceeding.

## Git Hygiene & PR Protocol

- **Preflight Branch Isolation**: Never start work on whatever branch happens to be checked out. Before editing any files:
  1. Verify working tree: `git status`.
  2. Sync to latest main: `git checkout main && git pull origin main`.
  3. Create a dedicated task branch: `git checkout -b agent/<tool>/<short-task-slug>` (for example, `agent/cursor/fix-auth-refresh`, `agent/claude/add-rate-limit`).
- **Commits**: Keep diffs small, scoped, and atomically committed.
- **Landing the Plane (PR Protocol)**: Deliver work via Pull Request, not direct push to main:
  1. Verify all tests, lints, or builds pass.
  2. **Memory Bank Gate**: Update `memory-bank/activeContext.md` (and `progress.md` if milestone finished) to reflect recent decisions, focus, and completed work. Never file a PR with stale memory context.
  3. Push task branch: `git push -u origin HEAD`.
  4. Open PR via GitHub CLI: `gh pr create --base main --fill` (or specify title & body with template checklist verified).
  5. Provide the clickable PR link in the final reply.
- **Stale locks**: Never remove Git lock files broadly. First verify no other Git process is active, then remove only the exact stale lock.
- Never push directly to `main` or rewrite shared history unless explicitly asked.

## Review Gate

Assess for behavioral regressions, edge cases, and unnecessary complexity. Prioritize P1/P2/P3, resolve, and validate fixes before declaring done.
