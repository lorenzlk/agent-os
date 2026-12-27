# Project

## Purpose
Public showcase and portable toolkit (`lorenzlk/agent-os`) for Logan Lorenz's multi-harness AI agent operating system: universal operating doctrine (`AGENTS.md` / `AGENTS.code.md`), repository continuity scaffolding (`init-agents.sh`), fail-closed skill security vetting (`scan-skills.sh`, `install-skill.sh`), and read-only cross-model adversarial PR review (`review-2nd.sh`).

## Target Users
Engineers, operators, and AI coding agents adopting a portable, harness-agnostic operating contract across Claude Code, Cursor, Codex, OpenCode, Antigravity, Hermes Agent, and DeepSeek Harness.

## Goals & Outcomes
- Publish a clean, reusable, self-contained reference of the agent operating contract and helper scripts.
- Make every script runnable out of the box on macOS (Bash 3.2) and Linux without external dependencies beyond standard CLI tools.
- Dogfood the repository's own `PROJECT.md`, `memory-bank/`, and PR template conventions.

## Scope Boundaries
- **In Scope**: Sanitized universal doctrine (`AGENTS.md`, `AGENTS.code.md`), multi-harness playbook (`HARNESS-PLAYBOOK.md`), portable Bash 3.2 scripts (`scripts/`), `README.md`, and repo-local `memory-bank/`.
- **Out of Scope**: Employer/company-specific operational configs, internal cloud project IDs, private monorepo paths, personal memory configs, and credentials.

## Invariants & Core Requirements
- `[invariant]` Repository is **public**: zero employer-specific names, internal repository paths, GCP project IDs, billing details, personal contact info, or secrets may ever enter the tree or git history.
- `[invariant]` All shell scripts in `scripts/` must be pure ASCII and macOS Bash 3.2 compatible (`bash -n` clean; braced `${var}` expansions; no multibyte characters adjacent to expansions).
- `[invariant]` `scripts/install-skill.sh` must remain fail-closed: stage in `TMPDIR`, block symlinks, require SkillSpector `SAFE` / score `0` / zero issues, and block executable scripts unless `--allow-exec` is explicitly passed.
- `[invariant]` `scripts/review-2nd.sh` must remain strictly read-only and filter sensitive untracked files (`.env*`, keys, credentials, secrets) before passing diffs to any external model.

## Success Criteria
- All scripts pass `bash -n`, pure-ASCII checks, and `--help` / dry-run smoke tests.
- Leak scan confirms zero private/company/personal tokens anywhere in the repository.
- Public GitHub repository `https://github.com/lorenzlk/agent-os` serves HTTP 200 with a clear, scannable `README.md`.
