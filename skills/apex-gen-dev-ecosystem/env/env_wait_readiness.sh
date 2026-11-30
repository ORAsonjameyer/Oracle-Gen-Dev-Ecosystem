#!/bin/sh
set -eu

usage() {
  echo "Usage: $0 <ords|vscode> <primary-url> <secondary-url-or-> <log-file> [timeout-seconds]" >&2
  exit 2
}

[ "$#" -ge 4 ] && [ "$#" -le 5 ] || usage
SERVICE=$1
PRIMARY_URL=$2
SECONDARY_URL=$3
LOG_FILE=$4
TIMEOUT=${5:-3600}
case "$SERVICE" in ords|vscode) ;; *) usage ;; esac
case "$TIMEOUT" in ''|*[!0-9]*) usage ;; esac

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "${APEX_GENDEV_INSTALL_ROOT:-$SCRIPT_DIR/../../..}" && pwd -P)
APEX_HOST_DIR=$(sh "$SCRIPT_DIR/env_resolve_apex_runtime_dir.sh")
export APEX_HOST_DIR
case "$LOG_FILE" in /*) ;; *) LOG_FILE="$REPO_ROOT/$LOG_FILE" ;; esac
LOG_PARENT=$(CDPATH= cd -- "$(dirname -- "$LOG_FILE")" 2>/dev/null && pwd -P) || {
  echo "The designated install log must be inside the repository log directory." >&2
  exit 1
}
if [ "$LOG_PARENT" != "$REPO_ROOT/workdir/logs" ] || [ -L "$LOG_FILE" ]; then
  echo "The designated install log must be a regular file inside workdir/logs/." >&2
  exit 1
fi

compose() { sh "$SCRIPT_DIR/env_run_compose.sh" --apex-dir "$APEX_HOST_DIR" "$@"; }

if [ ! -f "$LOG_FILE" ]; then
  echo "The designated install log does not exist: $LOG_FILE" >&2
  exit 1
fi

START=$(date +%s)
RETRY=0
LAST_LOG_CHECK=-30
APEX_READY=no
ORDS_READY=no
ORDS_HTTP_REPORTED=no
VSCODE_EXTENSION_READY=no
LAST_SIGNAL=not-checked

timestamp() { date '+%Y-%m-%d %H:%M:%S %Z'; }
http_code() {
  CODE=$(curl --noproxy 127.0.0.1 -sS -o /dev/null -w '%{http_code}' --max-time 8 "$1" 2>/dev/null || true)
  printf '%s' "${CODE:-000}"
}
is_http_ready() {
  case "$1" in 2??|3??) return 0 ;; *) return 1 ;; esac
}
log_event() {
  printf '%s | readiness | service=%s | elapsed=%ss | retry=%s | %s\n' \
    "$(timestamp)" "$SERVICE" "$(( $(date +%s) - START ))" "$RETRY" "$1" >> "$LOG_FILE"
}

while :; do
  NOW=$(date +%s)
  ELAPSED=$((NOW - START))
  PRIMARY_CODE=$(http_code "$PRIMARY_URL")
  SECONDARY_CODE=skip
  if [ "$SECONDARY_URL" != - ]; then
    SECONDARY_CODE=$(http_code "$SECONDARY_URL")
  fi

  # Current endpoints and the installed extension are authoritative. Startup
  # log lines are useful diagnostics but may have aged out of container logs.
  if [ "$SERVICE" = ords ]; then
    if is_http_ready "$PRIMARY_CODE"; then
      ORDS_READY=yes
      if [ "$ORDS_HTTP_REPORTED" = no ]; then
        echo "Installation progress [██████░░░░] 6/11 · 56% · ORDS is responding. Checking APEX Builder."
        log_event "progress=56 | ORDS endpoint responded with HTTP $PRIMARY_CODE"
        ORDS_HTTP_REPORTED=yes
      fi
    fi
    if is_http_ready "$SECONDARY_CODE"; then APEX_READY=yes; fi
  elif [ "$SERVICE" = vscode ]; then
    EXTENSION_LIST=$(compose exec -T vscode code-server --list-extensions --show-versions 2>/dev/null || true)
    if printf '%s\n' "$EXTENSION_LIST" | grep -Eqi '^oracle\.sql-developer@'; then
      VSCODE_EXTENSION_READY=yes
    fi
  fi

  if [ $((ELAPSED - LAST_LOG_CHECK)) -ge 30 ]; then
    LOG_OUTPUT=$(compose --no-ansi logs --tail=300 "$SERVICE" 2>&1 || true)
    LAST_LOG_CHECK=$ELAPSED
    case "$SERVICE" in
      ords)
        if printf '%s\n' "$LOG_OUTPUT" | grep -qi 'Oracle APEX has been installed'; then APEX_READY=yes; fi
        if printf '%s\n' "$LOG_OUTPUT" | grep -qi 'Oracle REST Data Services initialized'; then ORDS_READY=yes; fi
        LAST_SIGNAL="APEX=$APEX_READY ORDS=$ORDS_READY"
        ;;
      vscode)
        if printf '%s\n' "$LOG_OUTPUT" | grep -Eqi "Extension .* was successfully installed|Oracle SQL Developer for VS Code .* is already installed"; then
          VSCODE_EXTENSION_READY=yes
        fi
        LAST_SIGNAL="SQL-Developer-extension=$VSCODE_EXTENSION_READY"
        ;;
    esac
  fi

  log_event "HTTP=$PRIMARY_CODE secondary-HTTP=$SECONDARY_CODE $LAST_SIGNAL"
  READY=no
  if [ "$SERVICE" = ords ] && [ "$APEX_READY" = yes ] && [ "$ORDS_READY" = yes ] \
    && is_http_ready "$PRIMARY_CODE" && is_http_ready "$SECONDARY_CODE"; then
    READY=yes
  elif [ "$SERVICE" = vscode ] && [ "$VSCODE_EXTENSION_READY" = yes ] \
    && is_http_ready "$PRIMARY_CODE"; then
    READY=yes
  fi

  if [ "$READY" = yes ]; then
    log_event "ready | required HTTP routes and current application/extension state verified"
    exit 0
  fi

  if [ "$ELAPSED" -ge "$TIMEOUT" ]; then
    log_event "timeout | required HTTP route or current application/extension state missing"
    echo "Timed out waiting for $SERVICE readiness; see $LOG_FILE." >&2
    exit 1
  fi

  RETRY=$((RETRY + 1))
  sleep 10
done
