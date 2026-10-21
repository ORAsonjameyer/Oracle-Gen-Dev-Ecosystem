#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd -P)
RESET_SCRIPT="$SCRIPT_DIR/reset-playground.sh"
LOG_HELPER="$SCRIPT_DIR/log-event.sh"
READINESS_HELPER="$SCRIPT_DIR/wait-readiness.sh"
COMPOSE_FILE="$REPO_ROOT/compose.yml"
ENV_FILE="$SCRIPT_DIR/env/env.playground"
ENV_REL=skills/apex-gen-dev-ecosystem/env/env.playground
LOG_FILE=
STAGE=preflight

cd "$REPO_ROOT"

PROJECT_NAME=$(sed -n 's/^COMPOSE_PROJECT_NAME=//p' "$ENV_FILE" | tail -n 1)
case "$PROJECT_NAME" in
  ""|*[!A-Za-z0-9_-]*) echo "Invalid Compose project name in designated env file." >&2; exit 1 ;;
esac

if command -v podman-compose >/dev/null 2>&1; then
  compose() { podman-compose --env-file "$ENV_REL" -f compose.yml "$@"; }
elif command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  compose() { docker compose --env-file "$ENV_REL" -f compose.yml "$@"; }
else
  echo "Podman/Docker Compose is not installed." >&2
  exit 1
fi

log_event() {
  [ -n "$LOG_FILE" ] && sh "$LOG_HELPER" append "$LOG_FILE" "$1" >/dev/null
}

fail_log() {
  status=$?
  if [ -n "$LOG_FILE" ]; then
    log_event "install-failed | stage=$STAGE | exit=$status"
  fi
  exit "$status"
}
trap fail_log EXIT

echo "Resetting only project $PROJECT_NAME and deleting only old logs; downloads and apex/ will be kept."
printf 'DELETE %s\n2\n' "$PROJECT_NAME" | sh "$RESET_SCRIPT"

STAGE=preflight
LOG_FILE=$(sh "$LOG_HELPER" init "install-start | requested log-only reset complete; reuse existing downloads and extracted APEX")
mkdir -p "$REPO_ROOT/workdir/projects"
python3 "$SCRIPT_DIR/render-playground-howto.py" \
  "$REPO_ROOT/docs/howto_work_with_playground.md" \
  "$REPO_ROOT/workdir/projects/howto_work_with_playground.md" \
  "$ENV_FILE"

test -s "$REPO_ROOT/workdir/downloads/onnx/all_MiniLM_L12_v2.onnx"
test -s "$REPO_ROOT/workdir/downloads/apex/apex_26.2_en.zip"
test -s "$REPO_ROOT/workdir/downloads/vscode/sql-developer-linux-arm64-26.3.0.vsix" \
  || test -s "$REPO_ROOT/workdir/downloads/vscode/sql-developer-linux-x64-26.3.0.vsix"
test "$(sed -n 's/^[[:space:]]*Oracle APEX Version:[[:space:]]*//p' apex/images/apex_version.txt | head -n 1)" = 26.2
compose config --quiet
echo "Installation progress [█░░░░░░░░░] 1/11 · 9% · Preflight complete"
log_event "preflight-complete | existing ONNX, APEX 26.2, and SQL Developer package verified; Compose config valid"

STAGE=image-pull
echo "Installation progress [██░░░░░░░░] 2/11 · 18% · Pulling configured project images"
log_event "image-pull-start | services=oraclefree,ords,vscode"
compose pull oraclefree ords vscode
log_event "image-pull-complete | configured project images available"

wait_db_healthy() {
  service=$1
  timeout=${2:-3600}
  started=$(date +%s)
  last_logged=0
  while :; do
    now=$(date +%s)
    elapsed=$((now - started))
    status=$(compose ps 2>&1 || true)
    case "$status" in
      *healthy*)
        log_event "database-health | service=$service | healthy | elapsed=${elapsed}s"
        return 0
        ;;
      *unhealthy*)
        echo "$status" >&2
        log_event "database-health-failed | service=$service | unhealthy | elapsed=${elapsed}s"
        return 1
        ;;
    esac
    if [ $((elapsed - last_logged)) -ge 30 ]; then
      log_event "database-health-wait | service=$service | elapsed=${elapsed}s | state=starting"
      echo "Waiting for $service health ($elapsed seconds)."
      last_logged=$elapsed
    fi
    if [ "$elapsed" -ge "$timeout" ]; then
      log_event "database-health-timeout | service=$service | elapsed=${elapsed}s"
      echo "Timed out waiting for $service to become healthy; see $LOG_FILE." >&2
      return 1
    fi
    sleep 10
  done
}

STAGE=database-start
echo "Installation progress [███░░░░░░░] 3/11 · 27% · Starting database"
log_event "database-start | service=oraclefree"
compose up -d oraclefree
wait_db_healthy oraclefree

STAGE=vector-pool-activation
echo "Installation progress [████░░░░░░] 4/11 · 36% · Activating vector pool and building HNSW index"
log_event "vector-pool-restart | restarting only oraclefree to activate persisted VECTOR_MEMORY_SIZE"
compose restart oraclefree
wait_db_healthy oraclefree

VECTOR_CHECK=$(compose exec -T oraclefree sqlplus -s / as sysdba <<'SQL'
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET PAGESIZE 0 LINESIZE 200 FEEDBACK OFF HEADING OFF VERIFY OFF TRIMSPOOL ON
SELECT 'CDB_VECTOR_MEMORY_SIZE=' || VALUE FROM V$PARAMETER WHERE NAME = 'vector_memory_size';
ALTER SESSION SET CONTAINER = FREEPDB1;
SELECT 'PDB_VECTOR_MEMORY_SIZE=' || VALUE FROM V$PARAMETER WHERE NAME = 'vector_memory_size';
SELECT 'GENDEV_HNSW=' || INDEX_NAME || ':' || STATUS
  FROM DBA_INDEXES
 WHERE OWNER = 'GENDEV'
   AND INDEX_NAME = 'GD_KNOWLEDGE_CHUNKS_HNSW';
SELECT 'GENDEV_SCHEMA=' || USERNAME || ':' || ACCOUNT_STATUS
  FROM DBA_USERS
 WHERE USERNAME = 'GENDEV';
EXIT
SQL
)
printf '%s\n' "$VECTOR_CHECK"
printf '%s\n' "$VECTOR_CHECK" | grep -q 'CDB_VECTOR_MEMORY_SIZE=134217728'
printf '%s\n' "$VECTOR_CHECK" | grep -q 'PDB_VECTOR_MEMORY_SIZE=134217728'
printf '%s\n' "$VECTOR_CHECK" | grep -q 'GENDEV_HNSW=GD_KNOWLEDGE_CHUNKS_HNSW:VALID'
printf '%s\n' "$VECTOR_CHECK" | grep -q 'GENDEV_SCHEMA=GENDEV:OPEN'
log_event "vector-pool-verified | active CDB/PDB size=128M | HNSW=VALID | GENDEV=OPEN"

STAGE=ords-start
echo "Installation progress [█████░░░░░] 5/11 · 45% · Starting ORDS/APEX"
log_event "ords-start | service=ords"
compose up -d ords

set -a
. "$ENV_FILE"
set +a
ORDS_URL="http://127.0.0.1:${HOST_PORT:-8181}/ords/"
BUILDER_URL="http://127.0.0.1:${HOST_PORT:-8181}/ords/f?p=4550:1"
VSCODE_URL="http://127.0.0.1:${VSCODE_HOST_PORT:-8443}/"

STAGE=ords-readiness
echo "Installation progress [██████░░░░] 6/11 · 55% · Waiting for ORDS and APEX"
sh "$READINESS_HELPER" ords "$ORDS_URL" "$BUILDER_URL" "$LOG_FILE" 3600
log_event "ords-ready | ORDS and APEX routes returned successfully; startup signals verified"

STAGE=apex-workspace
echo "Installation progress [███████░░░] 7/11 · 64% · Preparing the GENDEV APEX workspace and user guide"
sh "$SCRIPT_DIR/provision-apex-workspace.sh"
log_event "apex-workspace-ready | workspace=GENDEV | parsing-schema=GENDEV | local how-to refreshed"

STAGE=vscode-start
echo "Installation progress [████████░░] 8/11 · 73% · Starting VS Code"
log_event "vscode-start | service=vscode"
compose up -d vscode

STAGE=vscode-readiness
echo "Installation progress [█████████░] 9/11 · 82% · Waiting for VS Code and SQL Developer extension"
sh "$READINESS_HELPER" vscode "$VSCODE_URL" - "$LOG_FILE" 1800
log_event "vscode-ready | endpoint and SQL Developer extension startup signal verified"

STAGE=apex-app-import
echo "Installation progress [██████████] 10/11 · 91% · Importing and verifying APEX app"
sh "$SCRIPT_DIR/apex/install-apex-application.sh"
log_event "apex-app-imported | app-id=100 | workspace=GENDEV | parsing-schema=GENDEV"

STAGE=final-verification
echo "Installation progress [██████████] 11/11 · 99% · Verifying application and services"
FINAL_STATUS=$(compose ps)
printf '%s\n' "$FINAL_STATUS"
printf '%s\n' "$FINAL_STATUS" | grep -q oraclefree
printf '%s\n' "$FINAL_STATUS" | grep -q ords
printf '%s\n' "$FINAL_STATUS" | grep -q vscode
APP_URL="http://127.0.0.1:${HOST_PORT:-8181}/ords/r/gendev/apex-gendev-ecosystem/home"
APP_HTTP_CODE=$(curl -sS -o /dev/null -w '%{http_code}' --max-time 20 "$APP_URL")
case "$APP_HTTP_CODE" in 200|302) ;; *) echo "APEX application endpoint returned HTTP $APP_HTTP_CODE." >&2; exit 1 ;; esac
log_event "install-complete | oraclefree, ORDS/APEX, VS Code, SQL Developer, vector pool, HNSW, GENDEV schema/workspace, app 100, and app endpoint verified | app_http=$APP_HTTP_CODE"
STAGE=complete
trap - EXIT
echo "Installation progress [██████████] 11/11 · 100% · Complete"
echo "Installation log: $LOG_FILE"
echo "APEX application URL: $APP_URL"
