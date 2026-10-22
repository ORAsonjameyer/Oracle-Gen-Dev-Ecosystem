#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd -P)
COMPOSE_FILE="$REPO_ROOT/compose.yml"
ENV_FILE="$SCRIPT_DIR/env/env.playground"
APEX_HOST_DIR=$(sh "$SCRIPT_DIR/resolve-apex-host-dir.sh")
export APEX_HOST_DIR

if command -v podman-compose >/dev/null 2>&1; then
  compose() { podman-compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE" "$@"; }
elif command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  compose() { docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE" "$@"; }
else
  echo "No installed Podman Compose or Docker Compose provider is available." >&2
  exit 1
fi

echo "=== Installed VS Code extensions ==="
compose exec -T vscode code-server --list-extensions --show-versions

echo "=== SQLcl and SQL Developer runtime paths ==="
compose exec -T vscode find /home/coder/.local/share/code-server/extensions \
  -type f \( -path '*/sqlcl/bin/sql' -o -path '*/dbtools/bin/dbtools' \) -print
