#!/bin/sh
set -eu

vsix_dir=/opt/oracle/vsix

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
  echo "Run vscode_download_sql_developer_vsix.sh before starting the vscode service." >&2
  exit 1
fi

selection_file="$vsix_dir/.selected-linux-$package_arch-vsix"
if [ ! -s "$selection_file" ]; then
  echo "No verified Oracle SQL Developer Linux $package_arch VSIX has been selected." >&2
  echo "Run vscode_download_sql_developer_vsix.sh before starting the vscode service." >&2
  exit 1
fi
vsix_filename=$(cat "$selection_file")
vsix_version=$(printf '%s\n' "$vsix_filename" | sed -nE "s/^sql-developer-linux-$package_arch-([0-9]+(\\.[0-9]+)+)\\.vsix$/\\1/p")
vsix_path="$vsix_dir/$vsix_filename"
if [ -z "$vsix_version" ] || [ ! -s "$vsix_path" ] || [ -L "$vsix_path" ]; then
  echo "The verified Oracle SQL Developer VSIX is missing or the selection is invalid." >&2
  exit 1
fi
installed_version=$(code-server --list-extensions --show-versions 2>/dev/null | awk -F@ 'tolower($1) == "oracle.sql-developer" { print $2; exit }')

if [ "$installed_version" != "$vsix_version" ]; then
  echo "Installing Oracle SQL Developer for VS Code ${vsix_version} from ${vsix_filename}."
  code-server --install-extension "$vsix_path" --force
else
  echo "Oracle SQL Developer for VS Code ${vsix_version} is already installed."
fi

project_root=/home/coder/project
sqlcl_resolver=/usr/local/bin/resolve_sqlcl.sh
if [ -f "$sqlcl_resolver" ]; then
  bundled_sqlcl=$(SQLCL_BIN= sh "$sqlcl_resolver" 2>/dev/null || true)
  if [ -n "$bundled_sqlcl" ] && [ -x "$bundled_sqlcl" ]; then
    export SQLCL_BIN="$bundled_sqlcl"
    export PATH="$(dirname "$bundled_sqlcl"):$PATH"
    echo "Bundled SQLcl is available in the VS Code terminal: $bundled_sqlcl"
  else
    echo "Warning: the SQL Developer extension was installed, but its bundled SQLcl executable was not located." >&2
  fi
fi

default_connection_setup=/usr/local/bin/ensure-default-connection.sh
if [ -f "$default_connection_setup" ]; then
  sh "$default_connection_setup"
fi

exec /usr/bin/entrypoint.sh --disable-workspace-trust --bind-addr 0.0.0.0:8080 "$project_root"
