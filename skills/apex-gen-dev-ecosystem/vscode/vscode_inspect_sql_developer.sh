#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../../.." && pwd -P)
APEX_HOST_DIR=$(sh "$SCRIPT_DIR/../env/env_resolve_apex_runtime_dir.sh")
export APEX_HOST_DIR

compose() { sh "$SCRIPT_DIR/../env/env_run_compose.sh" --apex-dir "$APEX_HOST_DIR" "$@"; }

echo "=== Installed VS Code extensions ==="
compose exec -T vscode code-server --list-extensions --show-versions

echo "=== SQLcl and SQL Developer runtime paths ==="
compose exec -T vscode find /home/coder/.local/share/code-server/extensions \
  -type f \( -path '*/sqlcl/bin/sql' -o -path '*/dbtools/bin/dbtools' \) -print
