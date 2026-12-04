#!/usr/bin/env bash
set -Eeuo pipefail

SNAPSHOT=false
case "${1-}" in
  '') ;;
  --snapshot) SNAPSHOT=true ;;
  *) printf 'Usage: %s [--snapshot]\n' "$0" >&2; exit 2 ;;
esac
[[ $# -le 1 ]] || { printf 'Expected at most one argument.\n' >&2; exit 2; }

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_DIR="$(CDPATH= cd -- "$SCRIPT_DIR/../../.." && pwd)"
APP_ID=100
PROJECTS_DIR="$REPO_DIR/workdir/projects"
SQL_EXPORT_ROOT="$PROJECTS_DIR/sql_export"
APP_SOURCE_DIR="$REPO_DIR/workdir/projects/apex-gendev-ecosystem"
for target in "$REPO_DIR/workdir" "$PROJECTS_DIR" "$APP_SOURCE_DIR" "$SQL_EXPORT_ROOT"; do
  [[ ! -L "$target" ]] || { printf 'Refusing symlinked export path: %s\n' "$target" >&2; exit 1; }
done
COMPOSE_RUNNER="$SCRIPT_DIR/../env/env_run_compose.sh"
APEX_HOST_DIR=$(sh "$SCRIPT_DIR/../env/env_resolve_apex_runtime_dir.sh")

compose() { sh "$COMPOSE_RUNNER" --apex-dir "$APEX_HOST_DIR" "$@"; }
SQLCL_BIN="$(compose exec -T vscode sh /usr/local/bin/resolve_sqlcl.sh)"
compose exec -T vscode test -x "$SQLCL_BIN"
[[ -d "$PROJECTS_DIR" ]] || { printf '%s\n' "The repository workspace directory is missing: $PROJECTS_DIR" >&2; exit 1; }

APEXLANG_STAGE_ROOT="$(mktemp -d "$PROJECTS_DIR/.apexlang-export.XXXXXX")"
APEXLANG_OUTPUT_DIR="$APEXLANG_STAGE_ROOT/export"
cleanup() { rm -rf -- "$APEXLANG_STAGE_ROOT"; }
trap cleanup EXIT HUP INT TERM
mkdir "$APEXLANG_OUTPUT_DIR"
CONTAINER_APEXLANG_OUTPUT_DIR="/home/coder/project/$(basename "$APEXLANG_STAGE_ROOT")/export"

if ! "$SNAPSHOT"; then
  RUN_ID="$(date '+%Y%m%d-%H%M%S')"
  SQL_OUTPUT_DIR="$SQL_EXPORT_ROOT/$RUN_ID"
  mkdir -p "$SQL_EXPORT_ROOT"
  mkdir "$SQL_OUTPUT_DIR"
  CONTAINER_SQL_OUTPUT_DIR="/home/coder/project/sql_export/$RUN_ID"
fi

{
  if ! "$SNAPSHOT"; then
    printf 'apex export -applicationid %s -exptype SQL -dir "%s" -skipExportDate -expOriginalIds\n' "$APP_ID" "$CONTAINER_SQL_OUTPUT_DIR"
  fi
  printf 'apex export -applicationid %s -exptype APEXLANG -dir "%s" -skipExportDate -expOriginalIds\nexit\n' "$APP_ID" "$CONTAINER_APEXLANG_OUTPUT_DIR"
} | compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground'
if ! "$SNAPSHOT"; then
  [[ -s "$SQL_OUTPUT_DIR/f${APP_ID}.sql" ]] || { printf '%s\n' 'Official SQL export is missing or empty.' >&2; exit 1; }
  printf 'Official APEX SQL export written to %s\n' "$SQL_OUTPUT_DIR"
fi
APP_FILE="$(find "$APEXLANG_OUTPUT_DIR" -type f -name application.apx -print -quit)"
[[ -n "$APP_FILE" ]] || { printf '%s\n' 'APEXlang export did not contain application.apx; existing source was preserved.' >&2; exit 1; }
NEW_APP_DIR="$(dirname "$APP_FILE")"
[[ -d "$NEW_APP_DIR/.apex" && -d "$NEW_APP_DIR/pages" && -d "$NEW_APP_DIR/shared-components" ]] || {
  printf '%s\n' 'APEXlang export is incomplete; existing source was preserved.' >&2
  exit 1
}

if "$SNAPSHOT"; then
  trap - EXIT HUP INT TERM
  printf 'Installed APEXlang snapshot for comparison: %s\n' "$NEW_APP_DIR"
  exit 0
fi

# Deployment settings belong to this local target. The official export omits
# workspace.name; preserve the already validated target and runtime overrides.
if [[ -f "$APP_SOURCE_DIR/deployments/default.json" ]]; then
  mkdir -p "$NEW_APP_DIR/deployments"
  cp "$APP_SOURCE_DIR/deployments/default.json" "$NEW_APP_DIR/deployments/default.json"
fi

# Keep the app directory's inode stable: VS Code has a read-only bind mount
# to that directory, in addition to its writable projects mount.
python3 - "$SCRIPT_DIR/.." "$NEW_APP_DIR" "$APP_SOURCE_DIR" "$APEXLANG_STAGE_ROOT/previous" <<'PY'
import sys
from pathlib import Path
sys.path.insert(0, str(Path(sys.argv[1]) / 'env'))
sys.path.insert(0, str(Path(sys.argv[1]) / 'apex'))
from env_runtime import promote_export
from apex_verify_application import verify_source
verify_source(Path(sys.argv[2]))
promote_export(*map(Path,sys.argv[2:]))
PY
printf 'Canonical APEXlang source refreshed in %s (no additional copy retained).\n' "$APP_SOURCE_DIR"
