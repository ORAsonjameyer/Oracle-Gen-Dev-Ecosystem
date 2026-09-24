#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
if ! SQLCL_BIN="$(SQLCL_BIN="${SQLCL_BIN:-}" sh "$SCRIPT_DIR/resolve_sqlcl.sh")"; then
  printf '%s\n' "SQLcl was not found. Run this validator from the VS Code terminal after the SQL Developer extension has been installed, or set SQLCL_BIN explicitly."
  exit 0
fi

printf '%s\n' "Using SQLcl: $SQLCL_BIN"

TEMP_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/apexlang-XXXXXX")"
TEMP_APP="$TEMP_ROOT/app"
mkdir "$TEMP_APP"
cp -R "$SCRIPT_DIR/.apex" "$SCRIPT_DIR/application.apx" "$SCRIPT_DIR/deployments" "$SCRIPT_DIR/pages" "$SCRIPT_DIR/shared-components" "$TEMP_APP/"
trap 'rm -rf -- "$TEMP_ROOT"' EXIT HUP INT TERM

"$SQLCL_BIN" -S /nolog <<SQLCL
whenever sqlerror exit sql.sqlcode
apex validate -input "$TEMP_APP"
exit
SQLCL
