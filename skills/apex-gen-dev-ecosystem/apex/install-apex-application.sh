#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd -P)
cd "$REPO_ROOT"

ENV_REL=skills/apex-gen-dev-ecosystem/env/env.playground
SOURCE_DIR=/home/coder/project/apex-gendev-ecosystem
SQLCL_RESOLVER=/usr/local/bin/resolve_sqlcl.sh
APEX_HOST_DIR=$(sh "$SCRIPT_DIR/resolve-apex-host-dir.sh")
export APEX_HOST_DIR

if command -v podman-compose >/dev/null 2>&1; then
  compose() { podman-compose --env-file "$ENV_REL" -f compose.yml "$@"; }
elif command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  compose() { docker compose --env-file "$ENV_REL" -f compose.yml "$@"; }
else
  echo "Podman/Docker Compose is not installed." >&2
  exit 1
fi

SQLCL_BIN=$(compose exec -T vscode "$SQLCL_RESOLVER")
compose exec -T vscode test -x "$SQLCL_BIN"

echo "Installation progress [██████████░] 10/11 · Validating and importing APEX application"
TARGET_CHECK=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "select case when user='GENDEV' and exists (select 1 from apex_workspace_schemas where workspace_name='GENDEV' and schema='GENDEV') then 'GENDEV_TARGET_READY' else 'WRONG_APEX_TARGET' end from dual")
case "$TARGET_CHECK" in
  *GENDEV_TARGET_READY*) ;;
  *)
    echo "Refusing the APEX import: the GENDEV database account or its GENDEV workspace mapping is not active." >&2
    exit 1
    ;;
esac

VALIDATION_OUTPUT=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "apex validate -input $SOURCE_DIR")
printf '%s\n' "$VALIDATION_OUTPUT"
printf '%s\n' "$VALIDATION_OUTPUT" | grep -Eq '^Validation successful\.$' || {
  echo "APEXlang validation did not report success; refusing to import." >&2
  exit 1
}

EXISTING_APP=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "select application_name from apex_applications where application_id=100")
case "$EXISTING_APP" in
  *"APEX GenDev Ecosystem"*|*"no rows selected"*) ;;
  *)
    echo "Application ID 100 is occupied by a different app; preserved it and stopped." >&2
    exit 1
    ;;
esac

compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "apex import -input $SOURCE_DIR"

APP_CHECK=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "select application_name||'|'||workspace from apex_applications where application_id=100; select count(*) from apex_application_pages where application_id=100 and page_id in (1,2,9999)")
printf '%s\n' "$APP_CHECK" | grep -q 'APEX GenDev Ecosystem|GENDEV'
printf '%s\n' "$APP_CHECK" | grep -q '3'
echo "APEX application 100 imported through database user GENDEV and verified in workspace GENDEV."
