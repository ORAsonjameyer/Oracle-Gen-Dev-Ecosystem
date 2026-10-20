#!/bin/sh
set -eu

vsix_dir=${SQLDEV_VSIX_CONTAINER_DIR:-/opt/oracle/vsix}

case "$(uname -m)" in
  arm64|aarch64)
    package_arch=arm64
    ;;
  amd64|x86_64)
    package_arch=x64
    ;;
  *)
    echo "Unsupported VS Code container architecture: $(uname -m)" >&2
    exit 1
    ;;
esac

if [ ! -d "$vsix_dir" ]; then
  echo "Oracle SQL Developer VSIX directory is missing: $vsix_dir" >&2
  echo "Run update-sql-developer-vsix.sh before starting the vscode service." >&2
  exit 1
fi

vsix_path=$(find "$vsix_dir" -maxdepth 1 -type f -name "sql-developer-linux-${package_arch}-*.vsix" -print | sort -V | tail -n 1)

if [ -z "$vsix_path" ]; then
  echo "No Oracle SQL Developer Linux ${package_arch} VSIX was found in $vsix_dir" >&2
  echo "Run update-sql-developer-vsix.sh before starting the vscode service." >&2
  exit 1
fi

vsix_filename=$(basename "$vsix_path")
vsix_version=$(printf '%s\n' "$vsix_filename" | sed -nE "s/^sql-developer-linux-${package_arch}-([0-9.]+)\\.vsix$/\\1/p")
installed_version=$(code-server --list-extensions --show-versions 2>/dev/null | awk 'tolower($1) == "oracle.sql-developer" { sub(/^.*@/, "", $1); print $1; exit }')

if [ "$installed_version" != "$vsix_version" ]; then
  echo "Installing Oracle SQL Developer for VS Code ${vsix_version} from ${vsix_filename}."
  code-server --install-extension "$vsix_path" --force
else
  echo "Oracle SQL Developer for VS Code ${vsix_version} is already installed."
fi

project_root=${VSCODE_PROJECT_DIR:-/home/coder/project}
sqlcl_resolver="$project_root/skills/apex-gen-dev-ecosystem/apex/resolve_sqlcl.sh"
if [ -x "$sqlcl_resolver" ]; then
  bundled_sqlcl=$(SQLCL_BIN= sh "$sqlcl_resolver" 2>/dev/null || true)
  if [ -n "$bundled_sqlcl" ] && [ -x "$bundled_sqlcl" ]; then
    export SQLCL_BIN="$bundled_sqlcl"
    export PATH="$(dirname "$bundled_sqlcl"):$PATH"
    echo "Bundled SQLcl is available in the VS Code terminal: $bundled_sqlcl"
  else
    echo "Warning: the SQL Developer extension was installed, but its bundled SQLcl executable was not located." >&2
  fi
fi

default_connection_setup="$project_root/skills/apex-gen-dev-ecosystem/vscode/ensure-default-connection.sh"
if [ -f "$default_connection_setup" ]; then
  sh "$default_connection_setup"
fi

exec /usr/bin/entrypoint.sh --disable-workspace-trust --bind-addr 0.0.0.0:8080 "$project_root"
