#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "${APEX_GENDEV_INSTALL_ROOT:-$SCRIPT_DIR/../../..}" && pwd -P)
LOG_HELPER="$SCRIPT_DIR/env_log_event.sh"
READINESS_HELPER="$SCRIPT_DIR/env_wait_readiness.sh"
ENV_FILE="$REPO_ROOT/env.playground"
LOG_FILE=
STAGE=preflight

cd "$REPO_ROOT"

PROJECT_NAME=$(sed -n 's/^COMPOSE_PROJECT_NAME=//p' "$ENV_FILE" | tail -n 1)
case "$PROJECT_NAME" in
  ""|*[!A-Za-z0-9_-]*) echo "Invalid Compose project name in designated env file." >&2; exit 1 ;;
esac

compose() { sh "$SCRIPT_DIR/env_run_compose.sh" --apex-dir "$APEX_HOST_DIR" "$@"; }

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

STAGE=preflight
LOG_FILE=$(sh "$LOG_HELPER" init "install-start | project=$PROJECT_NAME | preserve existing runtime data and local files; reset is a separate interactive action")
for target in "$REPO_ROOT/workdir" "$REPO_ROOT/workdir/projects" "$REPO_ROOT/workdir/downloads" \
  "$REPO_ROOT/workdir/downloads/apex" "$REPO_ROOT/workdir/downloads/onnx" \
  "$REPO_ROOT/workdir/downloads/vscode" "$REPO_ROOT/workdir/projects/apex-gendev-ecosystem"; do
  [ ! -L "$target" ] || { echo "Refusing symlinked installation directory: $target" >&2; exit 1; }
done
mkdir -p "$REPO_ROOT/workdir/projects/apex-gendev-ecosystem"

if [ -n "${APEX_GENDEV_INSTALL_ROOT:-}" ]; then
  cover_source="$SCRIPT_DIR/../../../images/gendevrealms-modern.png"
  cover_target="$REPO_ROOT/workdir/gendevrealms-modern.png"
  if [ ! -e "$cover_target" ] && [ ! -L "$cover_target" ]; then
    [ -s "$cover_source" ] || { echo "Missing source image for the playground README." >&2; exit 1; }
    (set -C; cat "$cover_source" > "$cover_target")
  fi
  [ -f "$cover_target" ] && [ ! -L "$cover_target" ] && [ -s "$cover_target" ] || {
    echo "The existing playground README image path is unusable: $cover_target" >&2
    exit 1
  }
fi

sh "$SCRIPT_DIR/../db/db_download_onnx_model.sh"
APEX_VERSION=$(sed -n 's/^APEX_VERSION=//p' "$ENV_FILE" | tail -n 1)
APEX_HOST_DIR=$(sed -n 's/^APEX_HOST_DIR=//p' "$ENV_FILE" | tail -n 1)
if [ "$APEX_VERSION" != "26.2" ] || [ "$APEX_HOST_DIR" != "./workdir/downloads/apex/apex-26.2" ]; then
  echo "This setup is pinned to APEX 26.2 at ./workdir/downloads/apex/apex-26.2; refusing a different APEX source or mount." >&2
  exit 1
fi
APEX_ARCHIVE="$REPO_ROOT/workdir/downloads/apex/apex_${APEX_VERSION}_en.zip"
APEX_DOWNLOAD_ID=

apex_archive_identity() {
  stat -c '%d:%i:%s:%y' -- "$1" 2>/dev/null || stat -f '%d:%i:%z:%m' "$1" 2>/dev/null
}

[ ! -L "$APEX_ARCHIVE" ] || { echo "Refusing a symlinked APEX archive." >&2; exit 1; }
if [ ! -s "$APEX_ARCHIVE" ]; then
  mkdir -p "$REPO_ROOT/workdir/downloads/apex"
  APEX_DOWNLOAD=$(mktemp "$REPO_ROOT/workdir/downloads/apex/.apex-download.XXXXXX")
  if ! curl -fL --retry 3 --connect-timeout 30 \
    "https://download.oracle.com/otn_software/apex/apex_${APEX_VERSION}_en.zip" -o "$APEX_DOWNLOAD" \
    || ! unzip -tq "$APEX_DOWNLOAD"; then
    rm -f -- "$APEX_DOWNLOAD"
    echo "Could not download and verify the APEX ZIP." >&2
    exit 1
  fi
  if [ -e "$APEX_ARCHIVE" ] || [ -L "$APEX_ARCHIVE" ]; then
    echo "APEX archive appeared during download; preserved both files." >&2
    exit 1
  fi
  if [ "${CODESPACES:-}" = true ] || [ -n "${APEX_GENDEV_INSTALL_ROOT:-}" ]; then
    APEX_DOWNLOAD_ID=$(apex_archive_identity "$APEX_DOWNLOAD" || true)
  fi
  mv "$APEX_DOWNLOAD" "$APEX_ARCHIVE"
  log_event "apex-download-complete | official pinned APEX archive downloaded and ZIP integrity verified"
fi
STAGE=sql-developer-download
log_event "sql-developer-download-start | checking Oracle's download page and VSIX cache"
SQLDEV_VERSION=$(sh "$SCRIPT_DIR/../vscode/vscode_download_sql_developer_vsix.sh")
log_event "sql-developer-package-verified | version=$SQLDEV_VERSION"
STAGE=preflight

if command -v shasum >/dev/null 2>&1; then
  APEX_ARCHIVE_SHA256=$(shasum -a 256 "$APEX_ARCHIVE" | awk '{print $1}')
elif command -v sha256sum >/dev/null 2>&1; then
  APEX_ARCHIVE_SHA256=$(sha256sum "$APEX_ARCHIVE" | awk '{print $1}')
else
  echo "A SHA-256 utility (shasum or sha256sum) is required to verify the pinned APEX archive." >&2
  exit 1
fi

APEX_HOST_DIR=$(sh "$SCRIPT_DIR/env_resolve_apex_runtime_dir.sh")
export APEX_HOST_DIR
APEX_TARGET="$REPO_ROOT/${APEX_HOST_DIR#./}"
APEX_MARKER="$APEX_TARGET/.playground-source-archive-sha256"
if [ -s "$APEX_TARGET/apexins.sql" ] && [ -s "$APEX_TARGET/images/apex_version.txt" ] \
  && [ "$(sed -n 's/^[[:space:]]*Oracle APEX Version:[[:space:]]*//p' "$APEX_TARGET/images/apex_version.txt" | head -n 1)" = "$APEX_VERSION" ] \
  && [ "$(cat "$APEX_MARKER" 2>/dev/null || true)" = "$APEX_ARCHIVE_SHA256" ]; then
  log_event "apex-package-reused | verified pinned APEX $APEX_VERSION package at $APEX_HOST_DIR; any conflicting path left untouched"
else
  command -v unzip >/dev/null 2>&1 || { echo "unzip is required to prepare the pinned APEX archive." >&2; exit 1; }
  APEX_STAGE="$REPO_ROOT/workdir/downloads/apex/.apex-${APEX_VERSION}-stage-$$"
  if ! mkdir "$APEX_STAGE"; then
    echo "The temporary APEX staging path already exists; it was left untouched: $APEX_STAGE" >&2
    exit 1
  fi
  if ! unzip -q "$APEX_ARCHIVE" -d "$APEX_STAGE"; then
    rm -rf "$APEX_STAGE"
    echo "Could not extract the pinned APEX $APEX_VERSION archive." >&2
    exit 1
  fi
  APEX_EXTRACTED="$APEX_STAGE/apex"
  APEX_EXTRACTED_VERSION=
  if [ -s "$APEX_EXTRACTED/images/apex_version.txt" ]; then
    APEX_EXTRACTED_VERSION=$(sed -n 's/^[[:space:]]*Oracle APEX Version:[[:space:]]*//p' "$APEX_EXTRACTED/images/apex_version.txt" | head -n 1)
  fi
  if [ ! -s "$APEX_EXTRACTED/apexins.sql" ] || [ "$APEX_EXTRACTED_VERSION" != "$APEX_VERSION" ]; then
    rm -rf "$APEX_STAGE"
    echo "The staged APEX archive does not contain the expected complete APEX $APEX_VERSION distribution." >&2
    exit 1
  fi
  printf '%s\n' "$APEX_ARCHIVE_SHA256" > "$APEX_EXTRACTED/.playground-source-archive-sha256"
  if [ -e "$APEX_TARGET" ] || [ -L "$APEX_TARGET" ]; then
    rm -rf "$APEX_STAGE"
    echo "The resolver selected a path that became occupied; existing content was left untouched: $APEX_TARGET" >&2
    exit 1
  fi
  mv "$APEX_EXTRACTED" "$APEX_TARGET"
  # The signed Oracle ZIP also has a top-level META-INF directory; discard the
  # installer-owned staging tree after moving its verified apex/ payload.
  rm -rf "$APEX_STAGE"
  log_event "apex-package-prepared | extracted verified APEX $APEX_VERSION archive into $APEX_HOST_DIR; any conflicting path left untouched"
fi
test "$(sed -n 's/^[[:space:]]*Oracle APEX Version:[[:space:]]*//p' "$APEX_TARGET/images/apex_version.txt" | head -n 1)" = "$APEX_VERSION"
compose config --quiet
echo "Installation progress [█░░░░░░░░░] 1/11 · 9% · Preflight complete"
log_event "preflight-complete | existing ONNX, pinned APEX 26.2, and SQL Developer package verified; Compose config valid"
STAGE=apexlang-references
echo "Preparing the current Oracle APEXlang basic references for APEX $APEX_VERSION."
REFERENCE_INFO=$(python3 "$SCRIPT_DIR/env_prepare_apexlang_references.py" "$REPO_ROOT" "$APEX_VERSION")
echo "$REFERENCE_INFO"
log_event "apexlang-references-ready | $REFERENCE_INFO"

STAGE=image-pull
echo "Installation progress [██░░░░░░░░] 2/11 · 18% · Pulling configured project images"
log_event "image-pull-start | services=oraclefree,ords,vscode,llama"
compose pull oraclefree ords vscode llama
log_event "image-pull-complete | configured project images available"

wait_db_healthy() {
  service=$1
  timeout=${2:-3600}
  started=$(date +%s)
  last_logged=0
  while :; do
    now=$(date +%s)
    elapsed=$((now - started))
    # Read the health state produced by compose.yml's oraclefree healthcheck.
    # podman-compose ps has no service filter, so select this project's named service.
    container_id=
    for candidate_id in $(compose ps -q 2>/dev/null || true); do
      if command -v podman-compose >/dev/null 2>&1; then
        candidate_name=$(podman inspect --format '{{.Name}}' "$candidate_id" 2>/dev/null || true)
      else
        candidate_name=$(docker inspect --format '{{.Name}}' "$candidate_id" 2>/dev/null || true)
      fi
      candidate_name=${candidate_name#/}
      case "$candidate_name" in
        "${PROJECT_NAME}_${service}_"*|"${PROJECT_NAME}-${service}-"*)
          container_id=$candidate_id
          break
          ;;
      esac
    done
    status=starting
    if [ -n "$container_id" ]; then
      if command -v podman-compose >/dev/null 2>&1; then
        status=$(podman inspect --format '{{.State.Health.Status}}' "$container_id" 2>/dev/null || true)
      else
        status=$(docker inspect --format '{{.State.Health.Status}}' "$container_id" 2>/dev/null || true)
      fi
    fi
    case "$status" in
      healthy)
        log_event "database-health | service=$service | healthy | elapsed=${elapsed}s"
        return 0
        ;;
      unhealthy)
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
echo "Installation progress [████░░░░░░] 4/11 · 36% · Activating vector pool"
VECTOR_ACTIVE=$(compose exec -T oraclefree sqlplus -s / as sysdba <<'SQL'
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET PAGESIZE 0 FEEDBACK OFF HEADING OFF
SELECT 'ACTIVE_VECTOR_POOL='||VALUE FROM V$PARAMETER WHERE NAME='vector_memory_size';
EXIT
SQL
)
if ! printf '%s\n' "$VECTOR_ACTIVE" | grep -q 'ACTIVE_VECTOR_POOL=134217728'; then
  log_event "vector-pool-restart | persisting 128M and restarting only oraclefree; existing volume preserved"
  compose exec -T oraclefree sqlplus -s / as sysdba <<'SQL'
WHENEVER SQLERROR EXIT SQL.SQLCODE
ALTER SYSTEM SET VECTOR_MEMORY_SIZE=128M SCOPE=SPFILE;
EXIT
SQL
  compose restart oraclefree
  wait_db_healthy oraclefree
fi

VECTOR_CHECK=$(compose exec -T oraclefree sqlplus -s / as sysdba <<'SQL'
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET PAGESIZE 0 LINESIZE 200 FEEDBACK OFF HEADING OFF VERIFY OFF TRIMSPOOL ON
SELECT 'CDB_VECTOR_MEMORY_SIZE=' || VALUE FROM V$PARAMETER WHERE NAME = 'vector_memory_size';
ALTER SESSION SET CONTAINER = FREEPDB1;
SELECT 'PDB_VECTOR_MEMORY_SIZE=' || VALUE FROM V$PARAMETER WHERE NAME = 'vector_memory_size';
SELECT 'GENDEV_SCHEMA=' || USERNAME || ':' || ACCOUNT_STATUS
  FROM DBA_USERS
 WHERE USERNAME = 'GENDEV';
EXIT
SQL
)
printf '%s\n' "$VECTOR_CHECK"
printf '%s\n' "$VECTOR_CHECK" | grep -q 'CDB_VECTOR_MEMORY_SIZE=134217728'
printf '%s\n' "$VECTOR_CHECK" | grep -q 'PDB_VECTOR_MEMORY_SIZE=134217728'
printf '%s\n' "$VECTOR_CHECK" | grep -q 'GENDEV_SCHEMA=GENDEV:OPEN'
log_event "vector-pool-verified | active CDB/PDB size=128M | GENDEV=OPEN"
compose exec -T oraclefree sqlplus -s / as sysdba < "$SCRIPT_DIR/../db/099_db_validation.sql"
log_event "database-validation-complete | ONNX model validation passed"

STAGE=ords-start
echo "Installation progress [█████░░░░░] 5/11 · 45% · Starting ORDS/APEX"
log_event "ords-start | service=ords"
compose up -d ords

HOST_PORT=$(sed -n 's/^HOST_PORT=//p' "$ENV_FILE" | tail -n 1)
VSCODE_HOST_PORT=$(sed -n 's/^VSCODE_HOST_PORT=//p' "$ENV_FILE" | tail -n 1)
case "$HOST_PORT" in ''|*[!0-9]*) echo "Invalid ORDS port in designated env file." >&2; exit 1 ;; esac
case "$VSCODE_HOST_PORT" in ''|*[!0-9]*) echo "Invalid VS Code port in designated env file." >&2; exit 1 ;; esac
ORDS_URL="http://127.0.0.1:${HOST_PORT}/ords/"
BUILDER_URL="http://127.0.0.1:${HOST_PORT}/ords/f?p=4550:1"
VSCODE_URL="http://127.0.0.1:${VSCODE_HOST_PORT}/"

STAGE=ords-readiness
echo "Installation progress [██████░░░░] 6/11 · 55% · Waiting for ORDS and APEX"
sh "$READINESS_HELPER" ords "$ORDS_URL" "$BUILDER_URL" "$LOG_FILE" 3600
echo "Installation progress [██████░░░░] 6/11 · 57% · APEX Builder is responding. Verifying APEX in the database."
log_event "progress=57 | APEX Builder responded | checking APEX registry status"
APEX_STATUS=$(compose exec -T oraclefree sqlplus -s / as sysdba <<'SQL'
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET PAGESIZE 0 FEEDBACK OFF HEADING OFF
ALTER SESSION SET CONTAINER = FREEPDB1;
SELECT 'APEX=' || VERSION || ':' || STATUS FROM DBA_REGISTRY WHERE COMP_ID = 'APEX';
EXIT
SQL
)
printf '%s\n' "$APEX_STATUS"
if ! printf '%s\n' "$APEX_STATUS" | grep -Eq '^[[:space:]]*APEX=26\.2(\.[0-9]+)*:VALID[[:space:]]*$'; then
  echo "APEX 26.2 must be VALID in FREEPDB1 before starting VS Code." >&2
  exit 1
fi
log_event "ords-ready | ORDS and APEX routes responded | APEX 26.2 VALID in FREEPDB1"

code_server_build() {
  version_output=$("$@") || return
  # Ignore the config message printed on first run.
  build=$(printf '%s\n' "$version_output" | awk '
    $1 ~ /^[0-9]+\.[0-9]+\.[0-9]+([+-][[:alnum:].+-]+)?$/ { print; exit }
  ')
  if [ -z "$build" ]; then
    echo "code-server did not report a version line." >&2
    return 1
  fi
  printf '%s\n' "$build"
}

STAGE=vscode-start
echo "Installation progress [███████░░░] 7/11 · 64% · Starting VS Code"
log_event "vscode-start | service=vscode"
EXPECTED_CODE_SERVER=$(code_server_build compose run -T --rm --no-deps --user root --entrypoint /bin/sh vscode -ec '
  mkdir -p /home/coder/.config /home/coder/.local /home/coder/.dbtools
  chown -R coder:coder /home/coder/.config /home/coder/.local /home/coder/.dbtools
  code-server --version
')
compose up -d vscode

STAGE=vscode-readiness
echo "Installation progress [████████░░] 8/11 · 73% · Waiting for VS Code and bundled SQLcl"
sh "$READINESS_HELPER" vscode "$VSCODE_URL" - "$LOG_FILE" 1800
RUNNING_CODE_SERVER=$(code_server_build compose exec -T vscode code-server --version)
if [ "$RUNNING_CODE_SERVER" != "$EXPECTED_CODE_SERVER" ]; then
  log_event "vscode-recreate | existing container still uses an older code-server build"
  compose up -d --no-deps --force-recreate vscode
  sh "$READINESS_HELPER" vscode "$VSCODE_URL" - "$LOG_FILE" 1800
  RUNNING_CODE_SERVER=$(code_server_build compose exec -T vscode code-server --version)
fi
if [ "$RUNNING_CODE_SERVER" != "$EXPECTED_CODE_SERVER" ]; then
  echo "VS Code did not start with the code-server build that was just pulled." >&2
  exit 1
fi
vscode_has_selected_extension() {
  extensions=$(compose exec -T vscode code-server --list-extensions --show-versions)
  printf '%s\n' "$extensions" | grep -Fixq "oracle.sql-developer@$SQLDEV_VERSION"
}
if ! vscode_has_selected_extension; then
  log_event "vscode-restart | activating verified SQL Developer $SQLDEV_VERSION in the existing container"
  compose restart vscode
  sh "$READINESS_HELPER" vscode "$VSCODE_URL" - "$LOG_FILE" 1800
fi
if ! vscode_has_selected_extension; then
  echo "VS Code did not load the verified SQL Developer extension $SQLDEV_VERSION." >&2
  exit 1
fi
# A file downloaded without a Git checkout may lack the executable bit.
SQLCL_BIN=$(compose exec -T vscode sh /usr/local/bin/resolve_sqlcl.sh)
compose exec -T vscode test -x "$SQLCL_BIN"
log_event "vscode-ready | code-server=$RUNNING_CODE_SERVER | SQL Developer=$SQLDEV_VERSION | bundled SQLcl executable"

STAGE=qwen-readiness
echo "Installation progress [█████████░] 9/11 · 82% · Starting local Qwen and waiting for the model"
log_event "qwen-start | service=llama"
# Do not fill the container-runtime filesystem while the database is running.
# An already complete cached model can be reused without allocating it again.
if ! compose run --rm -T --no-deps --entrypoint sh llama -c '
  cached=$(find -L /models/models--Qwen--Qwen3-8B-GGUF/snapshots -type f -name "*Q4_K_M.gguf" -size +4700M -print -quit 2>/dev/null || true)
  if [ -n "$cached" ]; then
    echo "Qwen model cache is present."
    exit 0
  fi
  available=$(df -Pk /models | awk "NR == 2 { print \$4 }")
  case "$available" in ""|*[!0-9]*) echo "Unable to determine local model storage." >&2; exit 1;; esac
  if [ "$available" -lt 7340032 ]; then
    echo "At least 7 GiB of free container-runtime storage is required to download Qwen 8B with a safety margin." >&2
    exit 1
  fi
'; then
  echo "Local Qwen storage preflight failed. Existing data and model caches were preserved." >&2
  exit 1
fi
compose up -d llama
python3 "$SCRIPT_DIR/../apex/apex_prepare_local_ai_service.py" --wait-only --log "$LOG_FILE"
STAGE=vscode-qwen-chat
echo "Checking the local Qwen chat endpoint from VS Code."
compose exec -T vscode sh -c 'code-server --list-extensions | grep -iq "^saoudrizwan\\.claude-dev$"'
MODEL_PROBE=$(compose exec -T vscode curl --noproxy llama -fsS --max-time 180 \
  -H 'Content-Type: application/json' \
  -d '{"model":"Qwen/Qwen3-8B-GGUF:Q4_K_M","messages":[{"role":"user","content":"Reply hello."}],"max_tokens":64}' \
  http://llama:8080/v1/chat/completions)
printf '%s' "$MODEL_PROBE" | python3 -c '
import json, sys
try:
    response = json.load(sys.stdin)
    text = response["choices"][0]["message"]["content"]
    if response.get("model") != "Qwen/Qwen3-8B-GGUF:Q4_K_M" or not isinstance(text, str) or not text.strip():
        raise ValueError("unexpected model or empty content")
except (ValueError, KeyError, IndexError, TypeError) as error:
    print("The local Qwen chat probe returned an invalid response: " + str(error), file=sys.stderr)
    sys.exit(1)
'
log_event "vscode-qwen-chat-api-ready | local chat completion returned; Cline configuration and UI not tested"
log_event "runtime-ready | Database, ORDS/APEX, VS Code/SQLcl, and Qwen verified"

STAGE=apex-workspace
echo "Installation progress [██████████] 10/11 · 91% · Preparing GENDEV, the data model, and App 100"
sh "$SCRIPT_DIR/env_provision_apex_workspace.sh"
log_event "apex-workspace-ready | workspace=GENDEV | parsing-schema=GENDEV | local how-to refreshed"

STAGE=qwen-service-and-app-source
python3 "$SCRIPT_DIR/../apex/apex_prepare_local_ai_service.py" --log "$LOG_FILE"
python3 "$SCRIPT_DIR/../apex/apex_generate_application.py" --log "$LOG_FILE"

STAGE=apex-app-import
sh "$SCRIPT_DIR/../apex/apex_import_application.sh" --installation-check --log "$LOG_FILE"
log_event "apex-app-imported | app-id=100 | workspace=GENDEV | parsing-schema=GENDEV"

STAGE=final-verification
echo "Installation progress [██████████] 11/11 · 99% · Verifying application and services"
FINAL_STATUS=$(compose ps)
printf '%s\n' "$FINAL_STATUS"
printf '%s\n' "$FINAL_STATUS" | grep -q oraclefree
printf '%s\n' "$FINAL_STATUS" | grep -q ords
printf '%s\n' "$FINAL_STATUS" | grep -q vscode
printf '%s\n' "$FINAL_STATUS" | grep -q llama
wait_db_healthy oraclefree
APP_URL="http://127.0.0.1:${HOST_PORT:-8181}/ords/r/gendev/apex-gendev-ecosystem/home"
APP_HTTP_CODE=$(curl --noproxy 127.0.0.1 -sS -o /dev/null -w '%{http_code}' --max-time 20 "$APP_URL")
case "$APP_HTTP_CODE" in 200|302) ;; *) echo "APEX application endpoint returned HTTP $APP_HTTP_CODE." >&2; exit 1 ;; esac
if [ -n "$APEX_DOWNLOAD_ID" ] && [ -f "$APEX_ARCHIVE" ] && [ ! -L "$APEX_ARCHIVE" ] \
  && [ "$(cd -P -- "${APEX_ARCHIVE%/*}" && pwd -P)" = "${APEX_ARCHIVE%/*}" ] \
  && [ "$(apex_archive_identity "$APEX_ARCHIVE")" = "$APEX_DOWNLOAD_ID" ]; then
  if rm -f -- "$APEX_ARCHIVE"; then
    log_event "apex-archive-removed | removed this run's downloaded ZIP after verification"
  else
    echo "Could not remove the downloaded APEX ZIP. The playground is ready to use." >&2
    log_event "apex-archive-cleanup-failed | downloaded ZIP retained"
  fi
fi
log_event "install-ready | app_http=$APP_HTTP_CODE | automated readiness checks passed | full acceptance and official export pending"
STAGE=complete
trap - EXIT
echo "Installation progress [██████████] 11/11 · 100% · Ready for local use"
echo "Full acceptance and official export are pending."
echo "Installation log: $LOG_FILE"
echo "APEX application URL: $APP_URL"
echo "APEX Builder URL: $BUILDER_URL"
echo "VS Code URL: ${VSCODE_URL}?folder=/home/coder/project"
