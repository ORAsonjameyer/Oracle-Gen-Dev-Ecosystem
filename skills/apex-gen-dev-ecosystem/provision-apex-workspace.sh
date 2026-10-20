#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd -P)
ENV_REL=skills/apex-gen-dev-ecosystem/env/env.playground
ENV_FILE="$SCRIPT_DIR/env/env.playground"
PROJECTS_DIR="$REPO_ROOT/workdir/projects"
SQL_FILE="$PROJECTS_DIR/.provision-apex-workspace.sql"
APEX_WORKSPACE_PASSWORD=

cd "$REPO_ROOT"
mkdir -p "$PROJECTS_DIR"

cleanup() {
  rm -f -- "$SQL_FILE"
  unset APEX_WORKSPACE_PASSWORD
}
trap cleanup EXIT

if command -v podman-compose >/dev/null 2>&1; then
  compose() { podman-compose --env-file "$ENV_REL" -f compose.yml "$@"; }
elif command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  compose() { docker compose --env-file "$ENV_REL" -f compose.yml "$@"; }
else
  echo "Podman/Docker Compose is not installed." >&2
  exit 1
fi

WORKSPACE_STATE=$(printf '%s\n' \
  "ALTER SESSION SET CONTAINER=FREEPDB1;" \
  "SELECT CASE WHEN EXISTS (SELECT 1 FROM apex_workspaces WHERE workspace='GENDEV') AND EXISTS (SELECT 1 FROM apex_workspace_schemas WHERE workspace_name='GENDEV' AND schema='GENDEV') THEN 'GENDEV_READY' WHEN EXISTS (SELECT 1 FROM apex_workspaces WHERE workspace='GENDEV') THEN 'GENDEV_EXISTS_WITHOUT_SCHEMA_MAPPING' ELSE 'GENDEV_MISSING' END FROM dual;" \
  "EXIT" | compose exec -T oraclefree sqlplus -s / as sysdba)

case "$WORKSPACE_STATE" in
  *GENDEV_READY*) ;;
  *GENDEV_EXISTS_WITHOUT_SCHEMA_MAPPING*)
    echo "The GENDEV APEX workspace exists without its GENDEV schema mapping; preserved it and stopped." >&2
    exit 1
    ;;
  *)
  APEX_WORKSPACE_PASSWORD=$(python3 "$SCRIPT_DIR/render-playground-howto.py" --new-workspace-password)
  cat > "$SQL_FILE" <<SQL
SET SERVEROUTPUT ON
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ALTER SESSION SET CONTAINER=FREEPDB1;
BEGIN
  APEX_INSTANCE_ADMIN.ADD_WORKSPACE(
    p_workspace => 'GENDEV',
    p_primary_schema => 'GENDEV',
    p_additional_schemas => NULL);
  COMMIT;
  APEX_UTIL.SET_SECURITY_GROUP_ID(APEX_UTIL.FIND_SECURITY_GROUP_ID('GENDEV'));
  APEX_UTIL.CREATE_USER(
    p_user_name => 'GENDEV_ADMIN',
    p_email_address => 'gendev-admin@localhost',
    p_web_password => '$APEX_WORKSPACE_PASSWORD',
    p_developer_privs => 'ADMIN:CREATE:DATA_LOADER:EDIT:HELP:MONITOR:SQL',
    p_default_schema => 'GENDEV',
    p_allow_access_to_schemas => 'GENDEV',
    p_change_password_on_first_use => 'N');
  COMMIT;
END;
/
EXIT
SQL
  chmod 600 "$SQL_FILE"
  cat "$SQL_FILE" | compose exec -T oraclefree sqlplus -s / as sysdba
  ;;
esac

APEX_WORKSPACE_ADMIN_PASSWORD="$APEX_WORKSPACE_PASSWORD" python3 "$SCRIPT_DIR/render-playground-howto.py" \
  "$REPO_ROOT/docs/howto_work_with_playground.md" \
  "$PROJECTS_DIR/howto_work_with_playground.md" \
  "$ENV_FILE"
