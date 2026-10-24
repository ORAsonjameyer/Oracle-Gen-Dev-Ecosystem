#!/bin/sh
set -eu

# Resolve SQLcl only from the SQL Developer for VS Code extension installed
# inside the playground container. Never fall back to the caller's PATH or an
# externally supplied SQLCL_BIN, which could select a host SQLcl version.

for root in \
  /home/coder/.local/share/code-server/extensions \
  /home/coder/.vscode-server/extensions \
  /home/coder/.vscode/extensions
do
  [ -d "$root" ] || continue

  bundled_sqlcl=$(find "$root" -type f -path '*/dbtools/sqlcl/bin/sql' -perm -111 -print -quit 2>/dev/null || true)
  if [ -n "$bundled_sqlcl" ]; then
    printf '%s\n' "$bundled_sqlcl"
    exit 0
  fi
done

printf '%s\n' "SQLcl was not found inside the installed SQL Developer for VS Code extension." >&2
printf '%s\n' "Run this inside the playground VS Code container after the pinned SQL Developer extension has been installed." >&2
exit 1
