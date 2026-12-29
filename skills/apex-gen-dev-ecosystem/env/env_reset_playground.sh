#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../../.." && pwd -P)
COMPOSE_FILE="$REPO_ROOT/compose.yml"
ENV_FILE="$REPO_ROOT/env.playground"
WORKDIR="$REPO_ROOT/workdir"
DOWNLOAD_DIR="$WORKDIR/downloads"
LOG_DIR="$WORKDIR/logs"
PROJECTS_DIR="$WORKDIR/projects"
APP_DIR="$PROJECTS_DIR/apex-gendev-ecosystem"

if [ ! -f "$COMPOSE_FILE" ] || [ ! -f "$ENV_FILE" ]; then
  echo "A Compose file or the designated environment file is missing; nothing was deleted." >&2
  exit 1
fi

check_paths() {
  for path in "$WORKDIR" "$DOWNLOAD_DIR" "$LOG_DIR" "$PROJECTS_DIR" "$APP_DIR"; do
    if [ -L "$path" ]; then
      echo "Refusing cleanup because this path is a symbolic link: $path" >&2
      return 1
    fi
  done
}
check_paths

APEX_HOST_DIR=$(sh "$SCRIPT_DIR/env_resolve_apex_runtime_dir.sh")
export APEX_HOST_DIR
PROJECT_NAME=$(sed -n 's/^COMPOSE_PROJECT_NAME=//p' "$ENV_FILE" | tail -n 1)
case "$PROJECT_NAME" in
  ""|*[!A-Za-z0-9_-]*)
    echo "Could not safely read COMPOSE_PROJECT_NAME from the designated env file." >&2
    exit 1
    ;;
esac

compose() { sh "$SCRIPT_DIR/env_run_compose.sh" --apex-dir "$APEX_HOST_DIR" "$@"; }

cat <<EOF
This reset permanently removes project $PROJECT_NAME: its containers, networks,
and the named volumes declared by the current Compose file, including database
and local model data. Older volumes not declared by this Compose file are preserved.

Choose which local files to delete as well. The new reset log is always kept.
The local generated app is workdir/projects/apex-gendev-ecosystem/.
Other projects, SQL exports, repository source, configuration, legacy ./apex/,
project images, and unrelated runtime resources are preserved.
EOF

ask() {
  while :; do
    printf '%s [y/N] ' "$1"
    if ! IFS= read -r ANSWER; then
      echo "Input ended; nothing was deleted." >&2
      exit 1
    fi
    case "$ANSWER" in
      [yY]|[yY][eE][sS]) ANSWER=yes; return ;;
      ""|[nN]|[nN][oO]) ANSWER=no; return ;;
      *) echo "Please answer yes or no." ;;
    esac
  done
}

# Collect every decision before changing runtime state or deleting local files.
ask 'Delete old logs?'
DELETE_LOGS=$ANSWER
ask 'Really delete the local generated APEX app?'
DELETE_APP=$ANSWER
ask 'Delete downloads, including the APEX package?'
DELETE_DOWNLOADS=$ANSWER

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
log_event "reset-start | project=$PROJECT_NAME | delete_logs=$DELETE_LOGS | delete_app=$DELETE_APP | delete_downloads=$DELETE_DOWNLOADS"
if compose down --volumes --remove-orphans; then
  log_event "compose-down | project containers, networks, and declared volumes removed; images preserved"
else
  status=$?
  log_event "compose-down-failed | exit=$status | local files were preserved"
  echo "Compose cleanup failed. Local files were preserved; see $LOG_FILE." >&2
  exit "$status"
fi

check_paths
delete_contents() {
  cleanup_dir=$1
  for entry in "$cleanup_dir"/* "$cleanup_dir"/.[!.]* "$cleanup_dir"/..?*; do
    [ -e "$entry" ] || [ -L "$entry" ] || continue
    [ "$entry" = "$LOG_FILE" ] && continue
    if ! rm -rf -- "$entry"; then
      log_event "local-cleanup-failed | path=$entry"
      echo "Could not fully clean $cleanup_dir. See $LOG_FILE." >&2
      return 1
    fi
  done
}

if [ "$DELETE_LOGS" = yes ]; then
  delete_contents "$LOG_DIR"
  log_event "old-log-cleanup | previous logs removed; current reset log preserved"
fi
if [ "$DELETE_APP" = yes ]; then
  if ! rm -rf -- "$APP_DIR"; then
    log_event "app-cleanup-failed | path=$APP_DIR"
    echo "Could not fully remove the local generated APEX app. See $LOG_FILE." >&2
    exit 1
  fi
  log_event "app-cleanup | local generated app removed from $APP_DIR"
fi
if [ "$DELETE_DOWNLOADS" = yes ]; then
  delete_contents "$DOWNLOAD_DIR"
  log_event "download-cleanup | downloads including the extracted APEX package removed"
fi

log_event "reset-complete | delete_logs=$DELETE_LOGS | delete_app=$DELETE_APP | delete_downloads=$DELETE_DOWNLOADS | other projects, SQL exports, repository source, configuration, legacy ./apex/, and images preserved"
echo "APEX Gen Dev Compose environment removed. Project images were kept."
echo "Local cleanup: old logs=$DELETE_LOGS; generated APEX app=$DELETE_APP; downloads=$DELETE_DOWNLOADS."
echo "Reset log: $LOG_FILE"
