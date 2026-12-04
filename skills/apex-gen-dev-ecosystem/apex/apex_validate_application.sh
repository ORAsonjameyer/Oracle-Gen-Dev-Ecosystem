#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_DIR="$(CDPATH= cd -- "$SCRIPT_DIR/../../.." && pwd)"
SOURCE_DIR="$REPO_DIR/workdir/projects/apex-gendev-ecosystem"
PROJECTS_DIR="$REPO_DIR/workdir/projects"
COMPOSE_RUNNER="$SCRIPT_DIR/../env/env_run_compose.sh"
APEX_HOST_DIR=$(sh "$SCRIPT_DIR/../env/env_resolve_apex_runtime_dir.sh")
[[ -d "$SOURCE_DIR" ]] || { printf '%s\n' "APEXlang source directory is missing: $SOURCE_DIR" >&2; exit 1; }
[[ -d "$PROJECTS_DIR" ]] || { printf '%s\n' "The repository workspace directory is missing: $PROJECTS_DIR" >&2; exit 1; }
[[ -d "$SOURCE_DIR/workspace-components" ]] || { printf '%s\n' "The APEXlang workspace-components directory is missing: $SOURCE_DIR/workspace-components" >&2; exit 1; }

compose() { sh "$COMPOSE_RUNNER" --apex-dir "$APEX_HOST_DIR" "$@"; }
SQLCL_BIN="$(compose exec -T vscode sh /usr/local/bin/resolve_sqlcl.sh)"
compose exec -T vscode test -x "$SQLCL_BIN"
printf '%s\n' "Using playground SQLcl: $SQLCL_BIN"

TEMP_ROOT="$(mktemp -d "$PROJECTS_DIR/.apexlang-validation.XXXXXX")"
TEMP_APP="$TEMP_ROOT/app"
mkdir "$TEMP_APP"
cp -R "$SOURCE_DIR/.apex" "$SOURCE_DIR/application.apx" "$SOURCE_DIR/deployments" "$SOURCE_DIR/pages" "$SOURCE_DIR/shared-components" "$SOURCE_DIR/workspace-components" "$TEMP_APP/"
CONTAINER_TEMP_APP="/home/coder/project/$(basename "$TEMP_ROOT")/app"
cleanup() { rm -rf -- "$TEMP_ROOT"; }
trap cleanup EXIT HUP INT TERM

VALIDATION_OUTPUT="$(compose exec -T vscode "$SQLCL_BIN" -S /nolog <<SQLCL
whenever sqlerror exit sql.sqlcode
apex validate -input "$CONTAINER_TEMP_APP"
exit
SQLCL
 )"
printf '%s\n' "$VALIDATION_OUTPUT"
if printf '%s\n' "$VALIDATION_OUTPUT" | grep -Eq 'APEXlang Compile Errors:|APEXLANG_LOCAL_CHECK_FAILED|^Error: '; then
  printf '%s\n' 'APEXlang validation failed.' >&2
  exit 1
fi
if ! printf '%s\n' "$VALIDATION_OUTPUT" | grep -Eq '^Validation successful\.$'; then
  printf '%s\n' 'APEXlang validation did not report success.' >&2
  exit 1
fi
