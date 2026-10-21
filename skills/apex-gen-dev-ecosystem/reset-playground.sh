#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd -P)
COMPOSE_FILE="$REPO_ROOT/compose.yml"
ENV_FILE="$REPO_ROOT/skills/apex-gen-dev-ecosystem/env/env.playground"
WORKDIR="$REPO_ROOT/workdir"
DOWNLOAD_DIR="$WORKDIR/downloads"
LOG_DIR="$WORKDIR/logs"
APEX_HOST_DIR=$(sh "$REPO_ROOT/skills/apex-gen-dev-ecosystem/resolve-apex-host-dir.sh")
export APEX_HOST_DIR

if [ ! -f "$COMPOSE_FILE" ] || [ ! -f "$ENV_FILE" ]; then
  echo "A Compose file or the designated environment file is missing; nothing was deleted." >&2
  exit 1
fi

if [ -L "$WORKDIR" ] || [ -L "$DOWNLOAD_DIR" ] || [ -L "$LOG_DIR" ]; then
  echo "Refusing cleanup because workdir/, workdir/downloads/, or workdir/logs/ is a symbolic link." >&2
  exit 1
fi

PROJECT_NAME=$(sed -n 's/^COMPOSE_PROJECT_NAME=//p' "$ENV_FILE" | tail -n 1)
case "$PROJECT_NAME" in
  ""|*[!A-Za-z0-9_-]*)
    echo "Could not safely read COMPOSE_PROJECT_NAME from the designated env file." >&2
    exit 1
    ;;
esac

if command -v podman-compose >/dev/null 2>&1; then
  compose() { podman-compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE" "$@"; }
elif command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  compose() { docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE" "$@"; }
else
  echo "No installed Podman Compose or Docker Compose provider is available; nothing was deleted." >&2
  exit 1
fi

cat <<EOF
This reset will permanently remove:
  - Compose project $PROJECT_NAME: its containers, networks, and named volumes (including database and llama model data)

Other containers and volumes (including db2601free), repository source,
configuration, the selected local APEX distribution ($APEX_HOST_DIR), legacy ./apex/, and project images are outside this reset.
EOF

printf 'To continue, type DELETE %s: ' "$PROJECT_NAME"
IFS= read -r CONFIRMATION || exit 1
if [ "$CONFIRMATION" != "DELETE $PROJECT_NAME" ]; then
  echo "Cancelled; nothing was deleted."
  exit 0
fi

cat <<'EOF'
Choose what to do with local files after the Compose reset:
  1) Keep downloads and logs
  2) Delete old logs only (the new reset log will be kept)
  3) Delete downloads and old logs (the new reset log will be kept)
Only workdir/downloads/ and old files in workdir/logs/ can be deleted.
EOF
printf 'Enter 1, 2, or 3: '
IFS= read -r FILE_CHOICE || exit 1
case "$FILE_CHOICE" in
  1) CLEANUP_CHOICE=keep ;;
  2) CLEANUP_CHOICE=logs ;;
  3) CLEANUP_CHOICE=downloads-and-logs ;;
  *) echo "Invalid choice; nothing was deleted."; exit 1 ;;
esac

mkdir -p "$LOG_DIR"
STAMP=$(date '+%Y%m%d-%H%M%S')
LOG_FILE="$LOG_DIR/reset-$STAMP.log"
(umask 077; set -C; : > "$LOG_FILE") || {
  echo "Could not create a unique reset log; nothing was deleted." >&2
  exit 1
}

log_event() {
  printf '%s | %s\n' "$(date '+%Y-%m-%d %H:%M:%S %Z')" "$1" >> "$LOG_FILE"
}

log_event "reset-start | project=$PROJECT_NAME | user confirmed exact project name | local_cleanup=$CLEANUP_CHOICE"
if compose down --volumes --remove-orphans; then
  log_event "compose-down | project containers, network, and declared volumes removed; images preserved"
else
  status=$?
  log_event "compose-down-failed | exit=$status | local files were preserved"
  echo "Compose cleanup failed. Local files were preserved; see $LOG_FILE." >&2
  exit "$status"
fi

delete_old_logs() {
  [ -d "$LOG_DIR" ] || return 0
  for entry in "$LOG_DIR"/* "$LOG_DIR"/.[!.]* "$LOG_DIR"/..?*; do
    [ -e "$entry" ] || [ -L "$entry" ] || continue
    [ "$entry" = "$LOG_FILE" ] && continue
    rm -rf "$entry"
  done
}

if [ "$CLEANUP_CHOICE" = logs ] || [ "$CLEANUP_CHOICE" = downloads-and-logs ]; then
  if ! delete_old_logs; then
    log_event "old-log-cleanup-failed"
    echo "Could not fully clean workdir/logs/. See $LOG_FILE." >&2
    exit 1
  fi
  log_event "old-log-cleanup | previous logs removed; current reset log preserved"
fi

if [ "$CLEANUP_CHOICE" = downloads-and-logs ] && [ -d "$DOWNLOAD_DIR" ]; then
  for entry in "$DOWNLOAD_DIR"/* "$DOWNLOAD_DIR"/.[!.]* "$DOWNLOAD_DIR"/..?*; do
    [ -e "$entry" ] || [ -L "$entry" ] || continue
    if ! rm -rf "$entry"; then
      log_event "download-cleanup-failed | path=$entry"
      echo "Could not fully clean workdir/downloads/. See $LOG_FILE." >&2
      exit 1
    fi
  done
  log_event "download-cleanup | contents of workdir/downloads/ removed"
fi

case "$CLEANUP_CHOICE" in
  downloads-and-logs) log_event "reset-complete | source, configuration, legacy ./apex/, project images, and current log preserved; downloads including extracted APEX distribution removed" ;;
  *) log_event "reset-complete | source, configuration, selected local APEX distribution=$APEX_HOST_DIR, legacy ./apex/, project images, and current log preserved" ;;
esac
echo "APEX Gen Dev Compose environment removed. Project images were kept."
case "$CLEANUP_CHOICE" in
  keep) echo "Downloads and existing logs were kept." ;;
  logs) echo "Old logs were deleted; downloads and the new reset log were kept." ;;
  downloads-and-logs) echo "Downloads and old logs were deleted; the new reset log was kept." ;;
esac
case "$CLEANUP_CHOICE" in
  downloads-and-logs) echo "Repository source, configuration, legacy ./apex/, and other containers/volumes remain; downloads including the extracted APEX distribution were deleted." ;;
  *) echo "Repository source, configuration, selected local APEX distribution ($APEX_HOST_DIR), legacy ./apex/, and other containers/volumes remain." ;;
esac
echo "Reset log: $LOG_FILE"
