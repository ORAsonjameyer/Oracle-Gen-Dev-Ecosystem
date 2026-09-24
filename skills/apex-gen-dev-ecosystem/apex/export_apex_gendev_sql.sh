#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_DIR="$(CDPATH= cd -- "$SCRIPT_DIR/../../.." && pwd)"
SQLCL_BIN="${SQLCL_BIN:-}"
APP_ID="${APEX_APPLICATION_ID:-100}"
CONNECTION="${SQLCL_CONNECT_STRING:-}"
EXPORT_ROOT="${APEX_EXPORT_DIR:-$REPO_DIR/workdir/apex-export}"

SQLCL_BIN="$(SQLCL_BIN="$SQLCL_BIN" sh "$SCRIPT_DIR/resolve_sqlcl.sh")" || {
  printf '%s\n' "SQLcl was not found. Run this from the VS Code terminal after the SQL Developer extension has been installed, or set SQLCL_BIN explicitly." >&2
  exit 1
}
[[ -n "$CONNECTION" ]] || { printf '%s\n' "Set SQLCL_CONNECT_STRING before exporting." >&2; exit 1; }

mkdir -p "$EXPORT_ROOT"
OUTPUT_DIR="$EXPORT_ROOT/$(date '+%Y%m%d-%H%M%S')"
mkdir "$OUTPUT_DIR"

"$SQLCL_BIN" -S "$CONNECTION" <<SQLCL
apex export -applicationid "$APP_ID" -exptype SQL -dir "$OUTPUT_DIR"
exit
SQLCL

printf 'Official APEX SQL export written to %s\n' "$OUTPUT_DIR"
