#!/bin/sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "${APEX_GENDEV_INSTALL_ROOT:-$SCRIPT_DIR/../../..}" && pwd -P)
LOG_DIR="$REPO_ROOT/workdir/logs"

usage() {
  echo "Usage: $0 init <event> | append <log-file> <event>" >&2
  exit 2
}

timestamp() { date '+%Y-%m-%d %H:%M:%S %Z'; }

case "${1:-}" in
  init)
    [ "$#" -eq 2 ] || usage
    [ ! -L "$REPO_ROOT/workdir" ] || {
      echo "Refusing to create logs through a workdir symbolic link." >&2
      exit 1
    }
    mkdir -p "$LOG_DIR"
    [ ! -L "$LOG_DIR" ] || {
      echo "Refusing to create logs through a symbolic link." >&2
      exit 1
    }
    LOG_PARENT=$(CDPATH= cd -- "$LOG_DIR" && pwd -P)
    [ "$LOG_PARENT" = "$LOG_DIR" ] || {
      echo "Refusing to create logs outside the repository." >&2
      exit 1
    }
    STAMP=$(date '+%Y%m%d-%H%M%S')
    LOG_FILE="$LOG_DIR/install-$STAMP.log"
    (umask 077; set -C; : > "$LOG_FILE") || {
      echo "Could not create a unique installation log." >&2
      exit 1
    }
    printf '%s | %s\n' "$(timestamp)" "$2" >> "$LOG_FILE"
    printf '%s\n' "$LOG_FILE"
    ;;
  append)
    [ "$#" -eq 3 ] || usage
    LOG_FILE=$2
    case "$LOG_FILE" in /*) ;; *) LOG_FILE="$REPO_ROOT/$LOG_FILE" ;; esac
    LOG_PARENT=$(CDPATH= cd -- "$(dirname -- "$LOG_FILE")" 2>/dev/null && pwd -P) || {
      echo "Refusing to append outside the repository log directory." >&2
      exit 1
    }
    [ "$LOG_PARENT" = "$LOG_DIR" ] && [ -f "$LOG_FILE" ] && [ ! -L "$LOG_FILE" ] || {
      echo "Refusing to append to a missing log or symbolic link." >&2
      exit 1
    }
    printf '%s | %s\n' "$(timestamp)" "$3" >> "$LOG_FILE"
    ;;
  *) usage ;;
esac
