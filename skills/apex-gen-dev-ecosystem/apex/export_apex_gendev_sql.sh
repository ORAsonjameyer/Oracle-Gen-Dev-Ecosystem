#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
SQLCL_BIN="${SQLCL_BIN:-}"
APP_ID="${APEX_APPLICATION_ID:-100}"
CONNECTION="${SQLCL_CONNECT_STRING:-}"
EXPORT_BASE="${APEX_EXPORT_DIR:-$SCRIPT_DIR}"
SQL_EXPORT_ROOT="${APEX_SQL_EXPORT_DIR:-$EXPORT_BASE/sql_export}"
APEXLANG_EXPORT_ROOT="${APEXLANG_EXPORT_DIR:-$EXPORT_BASE/APEXlang_export}"

SQLCL_BIN="$(SQLCL_BIN="$SQLCL_BIN" sh "$SCRIPT_DIR/resolve_sqlcl.sh")" || {
  printf '%s\n' "SQLcl was not found. Run this from the VS Code terminal after the SQL Developer extension has been installed, or set SQLCL_BIN explicitly." >&2
  exit 1
}
[[ -n "$CONNECTION" ]] || { printf '%s\n' "Set SQLCL_CONNECT_STRING before exporting." >&2; exit 1; }

RUN_ID="$(date '+%Y%m%d-%H%M%S')"
SQL_OUTPUT_DIR="$SQL_EXPORT_ROOT/$RUN_ID"
APEXLANG_OUTPUT_DIR="$APEXLANG_EXPORT_ROOT/$RUN_ID"
if [[ -e "$SQL_OUTPUT_DIR" || -e "$APEXLANG_OUTPUT_DIR" ]]; then
  printf 'Refusing to overwrite an existing export run: %s\n' "$RUN_ID" >&2
  exit 1
fi

mkdir -p "$SQL_EXPORT_ROOT" "$APEXLANG_EXPORT_ROOT"
mkdir "$SQL_OUTPUT_DIR" "$APEXLANG_OUTPUT_DIR"

"$SQLCL_BIN" -S "$CONNECTION" <<SQLCL
apex export -applicationid "$APP_ID" -exptype SQL -dir "$SQL_OUTPUT_DIR" -skipExportDate -expOriginalIds
apex export -applicationid "$APP_ID" -exptype APEXLANG -dir "$APEXLANG_OUTPUT_DIR" -skipExportDate -expOriginalIds
exit
SQLCL

printf 'Official APEX SQL export written to %s\n' "$SQL_OUTPUT_DIR"
printf 'Official APEXlang export written to %s\n' "$APEXLANG_OUTPUT_DIR"
