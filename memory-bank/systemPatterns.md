# System Patterns

## Architecture
- **Doctrine layer (`AGENTS.md`, `AGENTS.code.md`, `HARNESS-PLAYBOOK.md`):** Plain Markdown files read directly by any AI coding harness.
- **Scaffolding layer (`scripts/init-agents.sh`):** Idempotent Bash 3.2 generator that writes `AGENTS.md`, optional `AGENTS.code.md`, `PROJECT.md`, `memory-bank/*.md`, and `.github/pull_request_template.md` without overwriting existing files.
- **Security & review layer (`scripts/scan-skills.sh`, `scripts/install-skill.sh`, `scripts/review-2nd.sh`):** Fail-closed SkillSpector vetting and strictly read-only cross-model PR review.

## Repository Structure
- `README.md` — Public overview, architecture diagram, and quickstart.
- `AGENTS.md` — Universal operating contract.
- `AGENTS.code.md` — Code-repository engineering override.
- `HARNESS-PLAYBOOK.md` — Multi-harness routing matrix and cross-harness loops.
- `scripts/` — Portable Bash 3.2 + Python 3 stdlib scripts (`init-agents.sh`, `scan-skills.sh`, `install-skill.sh`, `review-2nd.sh`).
- `PROJECT.md` & `memory-bank/` — Dogfooded repo-local continuity files.
- `.github/pull_request_template.md` — Standard PR verification and memory-bank gate checklist.

## Design Conventions
- `[invariant]` Every script in `scripts/` uses `set -euo pipefail`, braced `${var}` expansions, pure ASCII output glyphs (`[ok]`, `[!]`, `->`), and macOS Bash 3.2 compatibility.
- `[invariant]` Zero private/company identifiers or credentials anywhere in the repository.

## Integrations & Boundaries
- Optional external CLIs invoked only by the user: `skillspector` (or `uvx`/`pipx`/`docker`), `claude`, `codex`, `gh`, `git`, `python3`.
