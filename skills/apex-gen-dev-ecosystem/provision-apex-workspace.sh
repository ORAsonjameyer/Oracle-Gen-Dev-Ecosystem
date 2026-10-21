#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd -P)
ENV_REL=skills/apex-gen-dev-ecosystem/env/env.playground
ENV_FILE="$SCRIPT_DIR/env/env.playground"
PROJECTS_DIR="$REPO_ROOT/workdir/projects"
SQL_FILE="$PROJECTS_DIR/.provision-apex-workspace.sql"
APEX_HOST_DIR=$(sh "$SCRIPT_DIR/resolve-apex-host-dir.sh")
export APEX_HOST_DIR
PLAYGROUND_PASSWORD=$(sed -n 's/^PLAYGROUND_PASSWORD=//p' "$ENV_FILE" | tail -n 1)
[ "$PLAYGROUND_PASSWORD" = "ChangeMe_VSCode_12345" ] || {
  echo "The local playground must use its documented non-production password." >&2
  exit 1
}

cd "$REPO_ROOT"
mkdir -p "$PROJECTS_DIR"

cleanup() {
  rm -f -- "$SQL_FILE"
  unset PLAYGROUND_PASSWORD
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
END;
/
EXIT
SQL
  chmod 600 "$SQL_FILE"
  cat "$SQL_FILE" | compose exec -T oraclefree sqlplus -s / as sysdba
  ;;
esac

# Synchronize all local playground credentials on each setup run. This is a
# disposable development environment; no production credentials are used.
cat > "$SQL_FILE" <<SQL
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ALTER SESSION SET CONTAINER=CDB\$ROOT;
ALTER USER SYS IDENTIFIED BY "$PLAYGROUND_PASSWORD" CONTAINER=ALL;
ALTER SESSION SET CONTAINER=FREEPDB1;
ALTER USER GENDEV IDENTIFIED BY "$PLAYGROUND_PASSWORD";
DECLARE
  l_user_id NUMBER;
BEGIN
  APEX_UTIL.SET_SECURITY_GROUP_ID(APEX_UTIL.FIND_SECURITY_GROUP_ID('GENDEV'));
  l_user_id := APEX_UTIL.GET_USER_ID('GENDEV');
  IF l_user_id IS NULL THEN
    APEX_UTIL.CREATE_USER(
      p_user_name => 'GENDEV',
      p_email_address => 'gendev@localhost',
      p_web_password => '$PLAYGROUND_PASSWORD',
      p_developer_privs => 'ADMIN:CREATE:DATA_LOADER:EDIT:HELP:MONITOR:SQL',
      p_default_schema => 'GENDEV',
      p_allow_access_to_schemas => 'GENDEV',
      p_change_password_on_first_use => 'N');
  ELSE
    APEX_UTIL.EDIT_USER(
      p_user_id => l_user_id,
      p_user_name => 'GENDEV',
      p_web_password => '$PLAYGROUND_PASSWORD',
      p_new_password => '$PLAYGROUND_PASSWORD',
      p_developer_roles => 'ADMIN:CREATE:DATA_LOADER:EDIT:HELP:MONITOR:SQL',
      p_default_schema => 'GENDEV',
      p_allow_access_to_schemas => 'GENDEV',
      p_account_locked => 'N',
      p_failed_access_attempts => 0,
      p_change_password_on_first_use => 'N',
      p_first_password_use_occurred => 'Y');
  END IF;

  APEX_UTIL.SET_SECURITY_GROUP_ID(APEX_UTIL.FIND_SECURITY_GROUP_ID('INTERNAL'));
  l_user_id := APEX_UTIL.GET_USER_ID('ADMIN');
  IF l_user_id IS NULL THEN
    APEX_UTIL.CREATE_USER(
      p_user_name => 'ADMIN',
      p_email_address => 'admin@localhost',
      p_web_password => '$PLAYGROUND_PASSWORD',
      p_developer_privs => 'ADMIN:CREATE:DATA_LOADER:EDIT:HELP:MONITOR:SQL',
      p_change_password_on_first_use => 'N');
  ELSE
    APEX_UTIL.EDIT_USER(
      p_user_id => l_user_id,
      p_user_name => 'ADMIN',
      p_web_password => '$PLAYGROUND_PASSWORD',
      p_new_password => '$PLAYGROUND_PASSWORD',
      p_developer_roles => 'ADMIN:CREATE:DATA_LOADER:EDIT:HELP:MONITOR:SQL',
      p_account_locked => 'N',
      p_failed_access_attempts => 0,
      p_change_password_on_first_use => 'N',
      p_first_password_use_occurred => 'Y');
  END IF;
  COMMIT;
END;
/
EXIT
SQL
chmod 600 "$SQL_FILE"
cat "$SQL_FILE" | compose exec -T oraclefree sqlplus -s / as sysdba

python3 "$SCRIPT_DIR/render-playground-howto.py" \
  "$REPO_ROOT/docs/howto_work_with_playground.md" \
  "$PROJECTS_DIR/howto_work_with_playground.md" \
  "$ENV_FILE"
