#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "${APEX_GENDEV_INSTALL_ROOT:-$SCRIPT_DIR/../../..}" && pwd -P)
ENV_FILE="$REPO_ROOT/env.playground"
APEX_VERSION=$(sed -n 's/^APEX_VERSION=//p' "$ENV_FILE" | tail -n 1)
CONFIGURED_PATH=$(sed -n 's/^APEX_HOST_DIR=//p' "$ENV_FILE" | tail -n 1)
case "$APEX_VERSION:$CONFIGURED_PATH" in
  26.2:./workdir/downloads/apex/apex-26.2) ;;
  *) echo "Unexpected pinned APEX version or host path in env.playground." >&2; exit 1 ;;
esac

APEX_ARCHIVE="$REPO_ROOT/workdir/downloads/apex/apex_${APEX_VERSION}_en.zip"
ARCHIVE_SHA256=
if [ -s "$APEX_ARCHIVE" ]; then
  if command -v shasum >/dev/null 2>&1; then
    ARCHIVE_SHA256=$(shasum -a 256 "$APEX_ARCHIVE" | awk '{print $1}')
  elif command -v sha256sum >/dev/null 2>&1; then
    ARCHIVE_SHA256=$(sha256sum "$APEX_ARCHIVE" | awk '{print $1}')
  fi
fi

configured_relative=${CONFIGURED_PATH#./}
configured_absolute="$REPO_ROOT/$configured_relative"
configured_parent=$(dirname "$configured_absolute")
configured_name=$(basename "$configured_absolute")

is_matching_package() {
  candidate=$1
  [ ! -L "$candidate" ] || return 1
  [ -s "$candidate/apexins.sql" ] || return 1
  [ -s "$candidate/images/apex_version.txt" ] || return 1
  installed_version=$(sed -n 's/^[[:space:]]*Oracle APEX Version:[[:space:]]*//p' "$candidate/images/apex_version.txt" | head -n 1)
  [ "$installed_version" = "$APEX_VERSION" ] || return 1
  marked_sha=$(cat "$candidate/.playground-source-archive-sha256" 2>/dev/null || true)
  [ -n "$marked_sha" ] || return 1
  [ -z "$ARCHIVE_SHA256" ] || [ "$marked_sha" = "$ARCHIVE_SHA256" ]
}

if is_matching_package "$configured_absolute"; then
  printf '%s\n' "$CONFIGURED_PATH"
  exit 0
fi

for candidate in "$configured_absolute"-playground-*; do
  [ -e "$candidate" ] || [ -L "$candidate" ] || continue
  if is_matching_package "$candidate"; then
    printf './%s/%s\n' "${configured_parent#"$REPO_ROOT/"}" "$(basename "$candidate")"
    exit 0
  fi
done

if [ ! -e "$configured_absolute" ] && [ ! -L "$configured_absolute" ]; then
  printf '%s\n' "$CONFIGURED_PATH"
  exit 0
fi

if [ -n "$ARCHIVE_SHA256" ]; then
  suffix=${ARCHIVE_SHA256%${ARCHIVE_SHA256#????????????}}
else
  suffix=local
fi
candidate="$configured_parent/$configured_name-playground-$suffix"
number=2
while [ -e "$candidate" ] || [ -L "$candidate" ]; do
  candidate="$configured_parent/$configured_name-playground-$suffix-$number"
  number=$((number + 1))
done
printf './%s/%s\n' "${configured_parent#"$REPO_ROOT/"}" "$(basename "$candidate")"
