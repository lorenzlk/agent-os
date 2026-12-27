# Agent OS

A portable operating contract, repository scaffolder, and security-first toolset for running multiple AI coding agents from one shared system.

Use this repository when you work across several agent harnesses—such as Claude Code, Cursor, OpenAI Codex, OpenCode, Antigravity, Hermes Agent, or DeepSeek Harness—and want consistent engineering standards, portable project memory, fail-closed skill vetting, and cross-model code review.

## Architecture

```text
Global Doctrine (AGENTS.md + AGENTS.code.md)
  │
  ├──► Repo Scaffolder (scripts/init-agents.sh)
  │      └──► PROJECT.md + memory-bank/ + .github/pull_request_template.md
  │
  ├──► Skill Security Gate (scripts/scan-skills.sh + scripts/install-skill.sh)
  │      └──► TMPDIR staging -> symlink check -> NVIDIA SkillSpector -> harness sync
  │
  └──► Cross-Model PR Review (scripts/review-2nd.sh)
         └──► Read-only Claude Code or Codex adversarial audit (P1 / P2 / P3)
```

## Core ideas

- **One doctrine, many harnesses:** `AGENTS.md` defines universal behavior (Plan -> Work -> Review -> Compound, grounding in live evidence, bounded delegation, structured escalations). `AGENTS.code.md` adds engineering-only rules (shell safety, error compaction, 3-strike retry cap, branch isolation, PR delivery).
- **Repo-local continuity:** Every repository keeps stable facts in `PROJECT.md` and changing execution state in `memory-bank/`. Because the files live in Git, any agent harness on any machine starts with the same context.
- **Dual-optimized memory:** `memory-bank/activeContext.md` stays under 40–50 lines with semantic lifecycle tags (`[active]`, `[done]`, `[blocked]`, `[decision]`, `[invariant]`, `[risk]`) so both agents and humans parse project state in seconds.
- **Zero implicit trust for skills:** Third-party skills and MCP tools run with agent permissions. `install-skill.sh` stages a snapshot in `TMPDIR`, rejects symlinks, and enforces a fail-closed [NVIDIA SkillSpector](https://github.com/NVIDIA/skillspector) static gate before installing.
- **Cross-model adversarial review:** Before merging high-risk changes (auth, billing, deploys, secrets, public copy), `review-2nd.sh` runs an independent model family in strict read-only mode and returns ranked `P1` / `P2` / `P3` findings.

## Quickstart

Clone the repository and make the scripts executable:

```bash
git clone https://github.com/lorenzlk/agent-os.git
cd agent-os
chmod +x scripts/*.sh
```

### 1. Scaffold a repository

To add `AGENTS.md`, `AGENTS.code.md`, `PROJECT.md`, `memory-bank/`, and `.github/pull_request_template.md` to an existing or new repository (idempotent—existing files are never overwritten), run:

```bash
./scripts/init-agents.sh --code /path/to/your-repo
```

Replace `/path/to/your-repo` with the target repository directory. Omit `--code` for non-code operations repositories.

### 2. Vet an external skill before installing

Install [NVIDIA SkillSpector](https://github.com/NVIDIA/skillspector) (`uv tool install 'skillspector[mcp] @ git+https://github.com/NVIDIA/skillspector.git'`), then scan any skill directory:

```bash
./scripts/scan-skills.sh /path/to/skill-dir --no-llm
```

To stage, verify fail-closed (`SAFE`, score `0`, zero issues, no symlinks), and install into your global skills directory (`~/.gemini/config/skills` by default, override with `DOCTRINE_SKILLS_SRC`):

```bash
./scripts/install-skill.sh /path/to/skill-dir --dry-run
./scripts/install-skill.sh /path/to/skill-dir
```

### 3. Run a read-only second-opinion review

From inside any Git repository, run an independent adversarial review against `origin/main`, uncommitted files, or a GitHub PR:

```bash
./scripts/review-2nd.sh                  # Claude Code against origin/main
./scripts/review-2nd.sh --codex          # OpenAI Codex against origin/main
./scripts/review-2nd.sh --uncommitted    # Staged, unstaged, and non-secret untracked files
./scripts/review-2nd.sh --pr 42          # Isolated GitHub PR diff (via gh CLI)
./scripts/review-2nd.sh --dry-run        # Print diff stats and command without invoking a model
```

## Repository contents

| Path | Purpose |
| :--- | :--- |
| `AGENTS.md` | Universal operating contract (mindset, main loop, grounding, memory protocol, delivery standards) |
| `AGENTS.code.md` | Code-repository override (debugging compaction, 3-strike cap, Bash 3.2 rules, Git/PR protocol) |
| `HARNESS-PLAYBOOK.md` | Multi-harness job routing matrix, repeatable cross-harness workflows, and model tiering |
| `scripts/init-agents.sh` | Idempotent repo scaffolder (`AGENTS.md`, `AGENTS.code.md`, `PROJECT.md`, `memory-bank/`, PR template) |
| `scripts/scan-skills.sh` | SkillSpector security scanner wrapper (`skillspector`, `uvx`, `pipx`, or Docker) |
| `scripts/install-skill.sh` | Single-front-door skill installer with `TMPDIR` staging, symlink block, and fail-closed JSON gate |
| `scripts/review-2nd.sh` | Strictly read-only cross-model adversarial PR reviewer (`--claude` / `--codex`) |
| `PROJECT.md` & `memory-bank/` | Live example of the continuity structure used in this repository |

## License

MIT. See `LICENSE`.
