#!/usr/bin/env bash
# install-skill.sh -- Single front door for vetting and installing global agent skills.
# Pure ASCII, Bash 3.2 compatible. Stages in TMPDIR, checks symlinks without pipefail
# hazards, vets staged copy via NVIDIA SkillSpector (fail-closed), installs into
# DOCTRINE_SKILLS_SRC (default: ~/.gemini/config/skills/<name>), and optionally
# propagates across harnesses when SKILL_SYNC_CMD or sync-doctrine is available.

set -euo pipefail

export PATH="/opt/homebrew/bin:/usr/local/bin:${HOME}/.local/bin:${HOME}/bin:${PATH:-/usr/bin:/bin}"

SKILLS_DEST="${DOCTRINE_SKILLS_SRC:-${HOME}/.gemini/config/skills}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

SCAN_BIN=""
if [ -x "${SCRIPT_DIR}/scan-skills.sh" ]; then
  SCAN_BIN="${SCRIPT_DIR}/scan-skills.sh"
elif command -v scan-skills.sh >/dev/null 2>&1; then
  SCAN_BIN="$(command -v scan-skills.sh)"
fi

SYNC_BIN="${SKILL_SYNC_CMD:-}"
if [ -z "${SYNC_BIN}" ]; then
  if [ -x "${HOME}/bin/sync-doctrine" ]; then
    SYNC_BIN="${HOME}/bin/sync-doctrine"
  else
    SYNC_BIN="$(command -v sync-doctrine || true)"
  fi
fi

SRC_DIR=""
SKILL_NAME=""
FORCE=0
ALLOW_EXEC=0
RUN_SYNC=1
DRY_RUN=0

usage() {
  cat <<'EOF'
Usage: install-skill.sh <skill-dir> [OPTIONS]

Single front door for vetting and installing global agent skills:
  1. Stages <skill-dir> in TMPDIR and blocks symlinks (eliminating scan/install races).
  2. Vets the staged copy via NVIDIA SkillSpector (--no-llm JSON gate; fail-closed).
  3. Installs into ${DOCTRINE_SKILLS_SRC:-~/.gemini/config/skills}/<name>/ (backup on --force).
  4. Optionally invokes ${SKILL_SYNC_CMD:-sync-doctrine} --local-only if installed.

Options:
  --name <name>   Override destination skill directory name (default: basename)
  --force         Replace an existing skill with backup/rollback safety
  --allow-exec    Allow executable scripts after manual review (still requires SAFE/0 score)
  --no-sync       Skip post-install harness sync hook
  --dry-run       Stage, vet, and preview install without modifying destination
  -h, --help      Show this help
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --name)
      shift
      if [ "$#" -eq 0 ]; then
        echo "[!] --name requires a value" >&2
        exit 2
      fi
      SKILL_NAME="$1"
      shift
      ;;
    --force)
      FORCE=1
      shift
      ;;
    --allow-exec)
      ALLOW_EXEC=1
      shift
      ;;
    --no-sync)
      RUN_SYNC=0
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    -*)
      echo "[!] Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
    *)
      if [ -z "${SRC_DIR}" ]; then
        SRC_DIR="$1"
      else
        echo "[!] Unexpected extra argument: $1" >&2
        usage >&2
        exit 2
      fi
      shift
      ;;
  esac
done

if [ -z "${SRC_DIR}" ]; then
  echo "[!] Missing <skill-dir>." >&2
  usage >&2
  exit 2
fi

if [ ! -d "${SRC_DIR}" ]; then
  echo "[!] Skill directory not found: ${SRC_DIR}" >&2
  exit 1
fi

SRC_ABS="$(cd "${SRC_DIR}" && pwd -P)"

if [ ! -f "${SRC_ABS}/SKILL.md" ]; then
  echo "[!] Missing SKILL.md inside ${SRC_ABS}" >&2
  exit 1
fi

if [ -z "${SKILL_NAME}" ]; then
  SKILL_NAME="$(basename "${SRC_ABS}")"
fi

case "${SKILL_NAME}" in
  [A-Za-z0-9]*)
    case "${SKILL_NAME}" in
      */*|*[!A-Za-z0-9._-]*)
        echo "[!] Invalid skill name '${SKILL_NAME}' (allowed: A-Z a-z 0-9 . _ -, starting alphanumeric)" >&2
        exit 2
        ;;
    esac
    ;;
  *)
    echo "[!] Invalid skill name '${SKILL_NAME}' (must start with A-Z, a-z, or 0-9)" >&2
    exit 2
    ;;
esac

if [ -z "${SCAN_BIN}" ]; then
  echo "[!] scan-skills.sh not found; refusing unvetted install." >&2
  exit 1
fi

DEST_PARENT="$(mkdir -p "${SKILLS_DEST}" && cd "${SKILLS_DEST}" && pwd -P)"
DEST_ABS="${DEST_PARENT}/${SKILL_NAME}"

if [ "${SRC_ABS}" = "${DEST_ABS}" ] && [ "${DRY_RUN}" -eq 0 ]; then
  echo "[!] Source and destination are the same path (${DEST_ABS})." >&2
  exit 2
fi

if [ -e "${DEST_ABS}" ] && [ "${FORCE}" -eq 0 ] && [ "${DRY_RUN}" -eq 0 ]; then
  echo "[!] Skill already exists at ${DEST_ABS} (pass --force to replace)." >&2
  exit 1
fi

TMP_WORK="$(mktemp -d "${TMPDIR:-/tmp}/install-skill.XXXXXX")"
TMP_STAGE="${TMP_WORK}/${SKILL_NAME}"
TMP_REPORT="${TMP_WORK}/report.json"
TMP_BACKUP=""
cleanup() {
  if [ -n "${TMP_BACKUP}" ] && [ -d "${TMP_BACKUP}" ] && [ ! -e "${DEST_ABS}" ]; then
    mv "${TMP_BACKUP}" "${DEST_ABS}" 2>/dev/null || true
  fi
  rm -rf "${TMP_WORK}"
}
trap cleanup EXIT

# 1. Stage snapshot in TMPDIR first so scanned bytes == installed bytes (no TOCTOU race)
mkdir -p "${TMP_STAGE}"
if command -v rsync >/dev/null 2>&1; then
  rsync -a --exclude '.git' --exclude '.DS_Store' "${SRC_ABS}/" "${TMP_STAGE}/"
else
  cp -R "${SRC_ABS}/." "${TMP_STAGE}/"
  rm -rf "${TMP_STAGE}/.git" "${TMP_STAGE}/.DS_Store"
fi

# 2. Fail-closed symlink check without pipeline/SIGPIPE pitfalls
SYMLINKS=""
if ! SYMLINKS="$(find "${TMP_STAGE}" -type l -print)"; then
  echo "[!] Failed to inspect staged directory for symlinks; refusing install." >&2
  exit 1
fi
if [ -n "${SYMLINKS}" ]; then
  echo "[!] Refusing skill containing symlinks:" >&2
  printf '%s\n' "${SYMLINKS}" | sed 's/^/    /' >&2
  exit 1
fi

# 3. Fail-closed SkillSpector gate on the exact staged copy
echo "-> vetting staged '${SKILL_NAME}' via SkillSpector (--no-llm fail-closed gate)..."
if ! "${SCAN_BIN}" "${TMP_STAGE}" --no-llm --format json --output "${TMP_REPORT}"; then
  echo "[!] SkillSpector execution failed; refusing install." >&2
  exit 1
fi

if ! python3 - "${TMP_REPORT}" "${ALLOW_EXEC}" <<'PYEOF'
import json
import sys

path = sys.argv[1]
allow_exec = sys.argv[2] == "1"
try:
    with open(path, "r", encoding="utf-8") as fh:
        data = json.load(fh)
except Exception as exc:
    print(f"[!] Failed to parse SkillSpector JSON report: {exc}", file=sys.stderr)
    sys.exit(1)

ok = data.get("execution_successful") is True
ra = data.get("risk_assessment") or {}
score = ra.get("score")
severity = str(ra.get("severity", "")).upper()
rec = str(ra.get("recommendation", "")).upper()
issues = data.get("issues") or []
meta = data.get("metadata") or {}
has_exec = bool(meta.get("has_executable_scripts"))

print(f"-> SkillSpector verdict: ok={ok} score={score} severity={severity} recommendation={rec} issues={len(issues)} exec_scripts={has_exec}")

if not ok or rec != "SAFE" or severity != "LOW" or score != 0 or len(issues) > 0:
    print("[!] SkillSpector gate BLOCKED installation:", file=sys.stderr)
    for item in issues[:10]:
        title = item.get("title") or item.get("rule_id") or "issue"
        sev = item.get("severity") or "UNKNOWN"
        print(f"    - [{sev}] {title}", file=sys.stderr)
    sys.exit(1)

if has_exec and not allow_exec:
    print("[!] Skill contains executable scripts; audit manually and re-run with --allow-exec if approved.", file=sys.stderr)
    sys.exit(1)
PYEOF
then
  exit 1
fi

if [ "${DRY_RUN}" -eq 1 ]; then
  echo "[ok] dry-run PASSED: would install '${SKILL_NAME}' -> ${DEST_ABS}"
  exit 0
fi

# 4. Safe swap into destination (backup + rollback if replace fails)
if [ -e "${DEST_ABS}" ]; then
  TMP_BACKUP="${TMP_WORK}/backup-${SKILL_NAME}"
  mv "${DEST_ABS}" "${TMP_BACKUP}"
fi
mv "${TMP_STAGE}" "${DEST_ABS}"
TMP_BACKUP=""
echo "[ok] installed vetted skill -> ${DEST_ABS}"

# 5. Optional cross-harness sync hook
if [ "${RUN_SYNC}" -eq 1 ] && [ -n "${SYNC_BIN}" ] && [ -x "${SYNC_BIN}" ]; then
  echo "-> propagating vetted skills via ${SYNC_BIN}..."
  "${SYNC_BIN}" --local-only --no-clipboard
fi
