#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_DIR="$(CDPATH= cd -- "$SCRIPT_DIR/../../.." && pwd)"
APP_ID=100
PROJECTS_DIR="$REPO_DIR/workdir/projects"
SQL_EXPORT_ROOT="$PROJECTS_DIR/sql_export"
APP_SOURCE_DIR="$REPO_DIR/workdir/projects/apex-gendev-ecosystem"
COMPOSE_RUNNER="$SCRIPT_DIR/../run-compose.sh"
APEX_HOST_DIR=$(sh "$SCRIPT_DIR/../resolve-apex-host-dir.sh")

compose() { sh "$COMPOSE_RUNNER" --apex-dir "$APEX_HOST_DIR" "$@"; }
SQLCL_BIN="$(compose exec -T vscode /usr/local/bin/resolve_sqlcl.sh)"
compose exec -T vscode test -x "$SQLCL_BIN"
[[ -d "$PROJECTS_DIR" ]] || { printf '%s\n' "The repository workspace directory is missing: $PROJECTS_DIR" >&2; exit 1; }

RUN_ID="$(date '+%Y%m%d-%H%M%S')"
SQL_OUTPUT_DIR="$SQL_EXPORT_ROOT/$RUN_ID"
if [[ -e "$SQL_OUTPUT_DIR" ]]; then
  printf 'Refusing to overwrite an existing export run: %s\n' "$RUN_ID" >&2
  exit 1
fi

mkdir -p "$SQL_EXPORT_ROOT" "$(dirname "$APP_SOURCE_DIR")"
mkdir "$SQL_OUTPUT_DIR"
APEXLANG_STAGE_ROOT="$(mktemp -d "$PROJECTS_DIR/.apexlang-export.XXXXXX")"
APEXLANG_OUTPUT_DIR="$APEXLANG_STAGE_ROOT/export"
mkdir "$APEXLANG_OUTPUT_DIR"
cleanup() { rm -rf -- "$APEXLANG_STAGE_ROOT"; }
trap cleanup EXIT HUP INT TERM
CONTAINER_SQL_OUTPUT_DIR="/home/coder/project/sql_export/$RUN_ID"
CONTAINER_APEXLANG_OUTPUT_DIR="/home/coder/project/$(basename "$APEXLANG_STAGE_ROOT")/export"

compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' <<SQLCL
apex export -applicationid "$APP_ID" -exptype SQL -dir "$CONTAINER_SQL_OUTPUT_DIR" -skipExportDate -expOriginalIds
apex export -applicationid "$APP_ID" -exptype APEXLANG -dir "$CONTAINER_APEXLANG_OUTPUT_DIR" -skipExportDate -expOriginalIds
exit
SQLCL

printf 'Official APEX SQL export written to %s\n' "$SQL_OUTPUT_DIR"
APP_FILE="$(find "$APEXLANG_OUTPUT_DIR" -type f -name application.apx -print -quit)"
[[ -n "$APP_FILE" ]] || { printf '%s\n' 'APEXlang export did not contain application.apx; existing source was preserved.' >&2; exit 1; }
NEW_APP_DIR="$(dirname "$APP_FILE")"
[[ -d "$NEW_APP_DIR/.apex" && -d "$NEW_APP_DIR/pages" && -d "$NEW_APP_DIR/shared-components" ]] || {
  printf '%s\n' 'APEXlang export is incomplete; existing source was preserved.' >&2
  exit 1
}

if [[ -e "$APP_SOURCE_DIR" ]]; then
  mv "$APP_SOURCE_DIR" "$APEXLANG_STAGE_ROOT/previous"
fi
if ! mv "$NEW_APP_DIR" "$APP_SOURCE_DIR"; then
  if [[ -e "$APEXLANG_STAGE_ROOT/previous" ]]; then
    mv "$APEXLANG_STAGE_ROOT/previous" "$APP_SOURCE_DIR"
  fi
  printf '%s\n' 'Could not promote the APEXlang export; restored the prior source.' >&2
  exit 1
fi
printf 'Canonical APEXlang source refreshed in %s (no additional copy retained).\n' "$APP_SOURCE_DIR"
