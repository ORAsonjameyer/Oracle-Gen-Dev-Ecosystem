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
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd -P)
COMPOSE_FILE="$REPO_ROOT/compose.yml"
ENV_FILE="$SCRIPT_DIR/env/env.playground"
APEX_HOST_DIR=$(sh "$SCRIPT_DIR/resolve-apex-host-dir.sh")
export APEX_HOST_DIR
case "$LOG_FILE" in /*) ;; *) LOG_FILE="$REPO_ROOT/$LOG_FILE" ;; esac

if command -v podman-compose >/dev/null 2>&1; then
  compose() { podman-compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE" "$@"; }
elif command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  compose() { docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE" "$@"; }
else
  echo "No installed Podman Compose or Docker Compose provider is available." >&2
  exit 1
fi

if [ ! -f "$LOG_FILE" ]; then
  echo "The designated install log does not exist: $LOG_FILE" >&2
  exit 1
fi

START=$(date +%s)
RETRY=0
LAST_LOG_CHECK=-30
APEX_READY=no
ORDS_READY=no
VSCODE_EXTENSION_READY=no
LAST_SIGNAL=not-checked

timestamp() { date '+%Y-%m-%d %H:%M:%S %Z'; }
http_code() {
  CODE=$(curl -sS -o /dev/null -w '%{http_code}' --max-time 8 "$1" 2>/dev/null || true)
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
    log_event "ready | HTTP routes and required startup signals verified"
    exit 0
  fi

  if [ "$ELAPSED" -ge "$TIMEOUT" ]; then
    log_event "timeout | required endpoint or startup signal missing"
    echo "Timed out waiting for $SERVICE readiness; see $LOG_FILE." >&2
    exit 1
  fi

  RETRY=$((RETRY + 1))
  sleep 10
done
