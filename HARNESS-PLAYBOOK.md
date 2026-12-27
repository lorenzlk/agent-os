# Multi-Harness Operating Playbook

Routing guide for operating multiple AI agent harnesses side by side without drift. Every harness reads the same universal doctrine (`AGENTS.md` and `AGENTS.code.md`) and shared vetted skills; this playbook defines **which harness to use for which job**.

---

## 1. Job-to-Harness Routing Matrix

| Job | Primary Harness | Why Here (Not Elsewhere) |
| :--- | :--- | :--- |
| **Primary interactive engineering & deploys** | **Antigravity** | Deep cloud/workspace tooling, native subagents, full verification loop. |
| **Parallel PR tracks, UI polish, mobile SSH** | **OpenCode** | Git worktree isolation (`~/Dev/.worktrees/`), built-in browser/DevTools verification, tiered subagents, shared TUI daemon over Mosh. |
| **Cross-model adversarial PR review** | **Claude Code** or **Codex** | Independent model family catches primary-model blind spots before merging high-risk PRs (auth, billing, rollback, infra, public copy). |
| **25–100 file mechanical repo sweeps** | **DeepSeek Harness (`dsh`)** | Scripted batched audits (Code Mode / PTC) inspect large file sets in one turn without flooding context. |
| **Always-on background ops & Slack triage** | **Hermes Agent** | Persistent daemon, Slack mobile triage, deterministic pre-filter cron jobs, long-term cross-session recall. |
| **GUI-only desktop & vendor portals** | **Codex (`computer-use`)** | Native desktop automation when a third-party UI has no API; enforce read-only/draft inspection first and human sign-off before live writes. |
| **Executive writing & non-code knowledge work** | **Claude Cowork** | Native long-term memory auto-loading for strategy notes, outreach, and research. |
| **Line-by-line editing & visual diffing** | **Cursor** | Fastest workflow when editing directly on keyboard and stepping through large diffs visually. |

---

## 2. Four Repeatable Cross-Harness Loops

### Loop A: Parallel PR Shipping with Worktree Isolation
1. Keep your primary feature track in one harness (for example, Antigravity).
2. Open a second independent track in a worktree-isolated harness (for example, OpenCode writing into a dedicated `git worktree`) so branches and working trees never collide.
3. Run tests/linters, update `memory-bank/`, and deliver each track through its own Pull Request against `main`.

### Loop B: Cross-Model Adversarial Review Before High-Risk Merges
Before merging changes touching auth, secrets, billing, rollback logic, CI/CD, or customer-facing pages, run `./scripts/review-2nd.sh`:

```bash
./scripts/review-2nd.sh                  # Read-only Claude Code review against origin/main
./scripts/review-2nd.sh --codex          # Read-only OpenAI Codex review against origin/main
./scripts/review-2nd.sh --uncommitted    # Staged, unstaged, and non-secret untracked files
./scripts/review-2nd.sh --pr 42          # Isolated GitHub PR diff (never touches local working tree)
```

Key safety properties:
- **Strictly read-only:** Claude runs with `--permission-mode dontAsk`, `--tools "Read,Grep,Glob"` (`""` in `--pr` mode), and `--strict-mcp-config --mcp-config '{"mcpServers":{}}' --disallowedTools 'mcp__*'` so zero external MCP tools load. Codex runs with `--sandbox read-only --ephemeral`.
- **Secret filtering:** Untracked `.env*`, `*.pem`, `*.key`, `*credentials*.json`, `*service_account*`, and `*secret*` files are skipped automatically and reported on `stderr`.
- **Ranked output:** Returns `P1` (must fix), `P2` (should fix), and `P3` (optional/bloat) findings with exact file paths and line numbers.

### Loop C: Large Repo Sweeps (Code Mode / Batched Scripts)
When auditing 25+ files for an invariant, security pattern, or copy drift:
1. Run a read-only batched script pass to emit a ranked `P1`/`P2`/`P3` table with file paths and line numbers only — do not mix auditing with editing.
2. Hand the verified findings list to an interactive engineering harness in a clean worktree to fix and test.

### Loop D: Quiet Always-On Background Ops
Pair recurring background jobs with a deterministic shell pre-filter script before invoking an LLM:
- Let a fast script gather git status, open PRs, CI health, or parity diffs first.
- Wake the model only when something changed, failed, or requires synthesis.
- Default to quiet operation: notify on meaningful state changes, failures, or required action rather than noisy heartbeat messages.

---

## 3. Model Tiering & Security Guardrails

### Three-Tier Model Routing
Route work by cognitive demand rather than using the heaviest model everywhere:
- **Architect tier (frontier reasoning):** System design, hard debugging, security review, and cross-model pre-merge checks.
- **Worker tier (fast mid-tier):** Bounded subagents, targeted edits, test generation, codebase exploration, and summarization.
- **Micro / deterministic tier:** Plain shell/Python scripts first; lightweight classifier models for routing, titles, and triage.

### Single Front Door for Global Skills
Never copy third-party skills piecemeal into individual harness folders (`~/.claude/skills`, `~/.codex/skills`, `~/.cursor/skills`). Instead:
1. Install every skill through `./scripts/install-skill.sh <skill-dir>`.
2. The installer copies a snapshot into `TMPDIR` (eliminating scan-to-install races), rejects symlinks, and enforces a fail-closed [NVIDIA SkillSpector](https://github.com/NVIDIA/skillspector) JSON gate (`SAFE`, `LOW` severity, score `0`, zero issues; executable scripts require explicit `--allow-exec` after manual audit).
3. Propagate vetted skills and doctrine from one canonical source across all harnesses, and run a periodic parity audit to catch drift.
