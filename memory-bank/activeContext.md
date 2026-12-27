# Active Context

## Current Focus
- `[done]` Initial public release of `lorenzlk/agent-os` (Dec 26): sanitized doctrine (`AGENTS.md`, `AGENTS.code.md`), multi-harness playbook (`HARNESS-PLAYBOOK.md`), portable Bash 3.2 scripts (`init-agents.sh`, `scan-skills.sh`, `install-skill.sh`, `review-2nd.sh`), `README.md`, and MIT `LICENSE`.

## Recent Decisions
- `[decision]` Keep `lorenzlk/agent-os` as a clean-history public showcase decoupled from private operational configs, internal monorepo paths, and personal memory setups.
- `[decision]` Generalized `review-2nd.sh` with `--codex-profile <name>` and `install-skill.sh` with `DOCTRINE_SKILLS_SRC` / `SKILL_SYNC_CMD` so external users can adopt both scripts without editing source paths.

## Constraints & Blockers
- `[none]`

## Next Steps
1. `[active]` Pin `lorenzlk/agent-os` on `github.com/lorenzlk` alongside a clean `lorenzlk/lorenzlk` profile README.
2. Periodically promote portable doctrine or script improvements from private working setups via PR after running a leak scan.
