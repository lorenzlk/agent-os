# Technical Context

## Stack & Runtimes
- Languages: Bash (macOS Bash 3.2+ compatible), Python 3 (stdlib only for JSON parsing in `install-skill.sh`), Markdown.
- External CLIs (optional per script): `git`, `gh`, `claude`, `codex`, `skillspector` (`uvx` / `pipx` / `docker`).
- Package Management: None (zero third-party runtime dependencies).

## Development Commands
| Task | Command |
|------|---------|
| Syntax-check scripts | `bash -n scripts/*.sh` |
| Pure-ASCII check on scripts | `python3 -c 'import glob,sys; bad=[f for f in glob.glob("scripts/*.sh") if not open(f,"rb").read().isascii()]; sys.exit(f"non-ascii: {bad}") if bad else print("[ok] pure ASCII")'` |
| Smoke-test scaffolder | `tmp=$(mktemp -d) && ./scripts/init-agents.sh --code "$tmp" && rm -rf "$tmp"` |
| Smoke-test help flags | `for s in scripts/*.sh; do "$s" --help >/dev/null && echo "[ok] $s"; done` |

## Environments & Configuration
- GitHub repo: `lorenzlk/agent-os` (public, MIT licensed, `delete-branch-on-merge` enabled).
- Optional environment variables (names only, never values): `DOCTRINE_SKILLS_SRC` (destination dir for `install-skill.sh`), `SKILL_SYNC_CMD` (post-install sync hook for `install-skill.sh`).
