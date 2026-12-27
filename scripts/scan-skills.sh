#!/usr/bin/env bash
# scan-skills.sh -- security scanner for AI agent skills using NVIDIA SkillSpector.
# Inspects SKILL.md, skill directories, and MCP configurations for prompt injection,
# excessive agency, data exfiltration, tool poisoning, and AST/runtime hazards.
#
# Usage:
#   ./scripts/scan-skills.sh [path] [options...]
#   ./scripts/scan-skills.sh ./my-skill/ --no-llm
#   ./scripts/scan-skills.sh ./my-skill/SKILL.md --format json --output report.json
#   ./scripts/scan-skills.sh --baseline .skillspector-baseline.yaml
#
# Requirements:
#   One of:
#     - skillspector CLI on PATH (uv tool install 'skillspector[mcp] @ git+https://github.com/NVIDIA/skillspector.git')
#     - uv / uvx
#     - pipx
#     - docker with skillspector image

set -euo pipefail

TARGET=""
EXTRA_ARGS=()
SHOW_HELP=0

for arg in "$@"; do
  case "${arg}" in
    -h|--help)
      SHOW_HELP=1
      ;;
    -*)
      EXTRA_ARGS+=("${arg}")
      ;;
    *)
      if [ -z "${TARGET}" ]; then
        TARGET="${arg}"
      else
        EXTRA_ARGS+=("${arg}")
      fi
      ;;
  esac
done

if [ "${SHOW_HELP}" -eq 1 ]; then
  cat <<'EOF'
Usage: ./scripts/scan-skills.sh [target-path] [skillspector options...]

Security scanner for agent skills and MCP tools via NVIDIA SkillSpector.

Arguments:
  target-path             Path to skill directory, SKILL.md, or repo (default: auto-detect)

Common options (passed to skillspector):
  --no-llm                Run fast static analysis only (skips LLM semantic evaluation)
  --format <fmt>          Output format: terminal (default), json, markdown, sarif
  --output <file>         Write scan report to file
  --baseline <file>       Suppress known baseline findings (.skillspector-baseline.yaml)
  --show-suppressed       Display findings that were suppressed by baseline

Install SkillSpector:
  uv tool install 'skillspector[mcp] @ git+https://github.com/NVIDIA/skillspector.git'
EOF
  exit 0
fi

# Auto-detect default target if none provided
if [ -z "${TARGET}" ]; then
  if [ -d "./skills" ]; then
    TARGET="./skills"
  elif [ -f "./SKILL.md" ]; then
    TARGET="./SKILL.md"
  else
    TARGET="."
  fi
fi

echo "scan-skills: inspecting '${TARGET}'..."

# Resolve runner: 1) local binary, 2) uvx, 3) pipx, 4) docker
RUNNER=""
if command -v skillspector >/dev/null 2>&1; then
  RUNNER="skillspector"
elif command -v uvx >/dev/null 2>&1; then
  RUNNER="uvx"
elif command -v pipx >/dev/null 2>&1; then
  RUNNER="pipx"
elif command -v docker >/dev/null 2>&1 && docker image inspect skillspector >/dev/null 2>&1; then
  RUNNER="docker"
fi

case "${RUNNER}" in
  skillspector)
    skillspector scan "${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"}" "${TARGET}"
    ;;
  uvx)
    echo "scan-skills: running via uvx..."
    uvx --from "git+https://github.com/NVIDIA/skillspector.git" skillspector scan "${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"}" "${TARGET}"
    ;;
  pipx)
    echo "scan-skills: running via pipx..."
    pipx run --spec "git+https://github.com/NVIDIA/skillspector.git" skillspector scan "${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"}" "${TARGET}"
    ;;
  docker)
    echo "scan-skills: running via Docker..."
    docker run --rm -v "${PWD}:/scan" -w /scan "ghcr.io/nvidia/skillspector:v2.12.0" scan "${EXTRA_ARGS[@]+"${EXTRA_ARGS[@]}"}" "${TARGET}"
    ;;
  *)
    cat >&2 <<'EOF'
[!] scan-skills: SkillSpector runner not found.

SkillSpector is required to perform security analysis on agent skills.
Install it using one of the following methods:

1. With uv (recommended):
   uv tool install 'skillspector[mcp] @ git+https://github.com/NVIDIA/skillspector.git'

2. With pipx:
   pipx install 'skillspector[mcp] @ git+https://github.com/NVIDIA/skillspector.git'

3. With Docker:
   docker build -t skillspector https://github.com/NVIDIA/skillspector.git
   # Then rerun ./scripts/scan-skills.sh

For MCP server integration:
   skillspector mcp
EOF
    exit 1
    ;;
esac
