#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_DIR="$(CDPATH= cd -- "$SCRIPT_DIR/../../.." && pwd)"
SOURCE_DIR="${APEXLANG_SOURCE_DIR:-$REPO_DIR/workdir/projects/apex-gendev-ecosystem}"
if ! SQLCL_BIN="$(SQLCL_BIN="${SQLCL_BIN:-}" sh "$SCRIPT_DIR/resolve_sqlcl.sh")"; then
  printf '%s\n' "SQLcl was not found. Run this validator from the VS Code terminal after the SQL Developer extension has been installed, or set SQLCL_BIN explicitly."
  exit 1
fi

printf '%s\n' "Using SQLcl: $SQLCL_BIN"
[[ -d "$SOURCE_DIR" ]] || { printf '%s\n' "APEXlang source directory is missing: $SOURCE_DIR" >&2; exit 1; }

TEMP_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/apexlang-XXXXXX")"
TEMP_APP="$TEMP_ROOT/app"
mkdir "$TEMP_APP"
cp -R "$SOURCE_DIR/.apex" "$SOURCE_DIR/application.apx" "$SOURCE_DIR/deployments" "$SOURCE_DIR/pages" "$SOURCE_DIR/shared-components" "$TEMP_APP/"
trap 'rm -rf -- "$TEMP_ROOT"' EXIT HUP INT TERM

VALIDATION_OUTPUT="$("$SQLCL_BIN" -S /nolog <<SQLCL
whenever sqlerror exit sql.sqlcode
apex validate -input "$TEMP_APP"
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
