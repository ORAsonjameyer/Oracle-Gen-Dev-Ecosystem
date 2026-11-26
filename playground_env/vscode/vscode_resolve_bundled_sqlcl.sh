#!/bin/sh
set -eu

# Resolve SQLcl only from the SQL Developer for VS Code extension installed
# inside the playground container. Never fall back to the caller's PATH or an
# externally supplied SQLCL_BIN, which could select a host SQLcl version.

extensions=$(code-server --list-extensions --show-versions)
version=$(printf '%s\n' "$extensions" | awk -F@ 'tolower($1) == "oracle.sql-developer" && $2 ~ /^[0-9]+(\.[0-9]+)+$/ {print $2; exit}')
if [ -z "$version" ]; then
  echo "Oracle SQL Developer for VS Code is not installed in the playground container." >&2
  exit 1
fi

for root in \
  /home/coder/.local/share/code-server/extensions \
  /home/coder/.vscode-server/extensions \
  /home/coder/.vscode/extensions
do
  for extension_dir in "$root/oracle.sql-developer-$version" "$root/oracle.sql-developer-$version"-*; do
    bundled_sqlcl="$extension_dir/dbtools/sqlcl/bin/sql"
    if [ -f "$bundled_sqlcl" ] && [ -x "$bundled_sqlcl" ]; then
      printf '%s\n' "$bundled_sqlcl"
      exit 0
    fi
  done
done

printf '%s\n' "SQLcl was not found inside SQL Developer for VS Code $version." >&2
exit 1
