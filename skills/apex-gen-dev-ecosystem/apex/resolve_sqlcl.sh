#!/bin/sh
set -eu

# Resolve SQLcl from the normal PATH or from the SQL Developer for VS Code
# extension. The extension bundles SQLcl and a JDK inside the VSIX.

if [ -n "${SQLCL_BIN:-}" ]; then
  case "$SQLCL_BIN" in
    */*)
      if [ -x "$SQLCL_BIN" ]; then
        printf '%s\n' "$SQLCL_BIN"
        exit 0
      fi
      ;;
    *)
      if command -v "$SQLCL_BIN" >/dev/null 2>&1; then
        command -v "$SQLCL_BIN"
        exit 0
      fi
      ;;
  esac
fi

if command -v sql >/dev/null 2>&1; then
  command -v sql
  exit 0
fi

for root in \
  /home/coder/.local/share/code-server/extensions \
  /home/coder/.vscode-server/extensions \
  /home/coder/.vscode/extensions \
  "${HOME:-}/.local/share/code-server/extensions" \
  "${HOME:-}/.vscode-server/extensions" \
  "${HOME:-}/.vscode/extensions"
do
  [ -n "$root" ] || continue
  [ -d "$root" ] || continue

  bundled_sqlcl=$(find "$root" -type f -path '*/extension/dbtools/sqlcl/bin/sql' -perm -111 -print -quit 2>/dev/null || true)
  if [ -n "$bundled_sqlcl" ]; then
    printf '%s\n' "$bundled_sqlcl"
    exit 0
  fi
done

printf '%s\n' "SQLcl was not found on PATH or inside the installed SQL Developer for VS Code extension." >&2
printf '%s\n' "Run this from the VS Code terminal after the extension has been installed, or set SQLCL_BIN explicitly." >&2
exit 1
