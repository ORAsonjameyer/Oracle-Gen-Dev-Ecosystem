#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "${APEX_GENDEV_INSTALL_ROOT:-$SCRIPT_DIR/../../..}" && pwd -P)
ENV_FILE="$REPO_ROOT/env.playground"
compose_path="$REPO_ROOT/compose.yml"
if [ "${1:-}" = --apex-dir ]; then
  selected_apex_dir=${2:-}
  shift 2
else
  selected_apex_dir=$(sh "$SCRIPT_DIR/env_resolve_apex_runtime_dir.sh")
fi
case "$selected_apex_dir" in
  ./workdir/downloads/apex/apex-26.2) ;;
  ./workdir/downloads/apex/apex-26.2-playground-*)
    suffix=${selected_apex_dir#./workdir/downloads/apex/apex-26.2-playground-}
    case "$suffix" in ""|*[!A-Za-z0-9_-]*) echo "Invalid selected APEX package path." >&2; exit 1 ;; esac
    ;;
  *) echo "The selected APEX mount must be the repository's pinned APEX 26.2 package path." >&2; exit 1 ;;
esac

# Prevent exported shell variables from overriding the repository's explicit
# Compose configuration, especially bind-mount paths and image/project names.
unset ORACLE_FREE_IMAGE DB_HOST_PORT ONNX_HOST_DIR ORACLE_PASSWORD APP_USER \
  APP_USER_PASSWORD ORDS_VERSION CONN_STRING ORACLE_PWD ORACLE_USER_PWD \
  APEX_HOST_DIR HOST_PORT VSCODE_VERSION VSCODE_PASSWORD VSCODE_HOST_PORT \
  VSCODE_WORKSPACE_DIR SQLDEV_VSIX_DIR COMPOSE_PROJECT_NAME COMPOSE_PROFILES \
  COMPOSE_FILE COMPOSE_ENV_FILES
APEX_HOST_DIR=$selected_apex_dir
export APEX_HOST_DIR

if command -v podman-compose >/dev/null 2>&1; then
  exec podman-compose --env-file "$ENV_FILE" -f "$compose_path" "$@"
elif command -v docker >/dev/null 2>&1 && docker compose version </dev/null >/dev/null 2>&1; then
  exec docker compose --env-file "$ENV_FILE" -f "$compose_path" "$@"
fi

echo "No installed Podman Compose or Docker Compose provider is available." >&2
exit 1
