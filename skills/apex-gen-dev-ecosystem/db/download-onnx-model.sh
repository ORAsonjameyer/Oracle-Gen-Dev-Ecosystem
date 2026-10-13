#!/usr/bin/env sh

# Download the public Oracle-augmented all-MiniLM-L12-v2 ONNX model.
# The artifact is intentionally stored below ignored workdir/ and is never
# committed to the repository.

set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../../.." && pwd -P)
WORKDIR_ROOT="$REPO_ROOT/workdir"
case "${ONNX_HOST_DIR:-./workdir/downloads/onnx}" in
  ./workdir/downloads/onnx|workdir/downloads/onnx|"$WORKDIR_ROOT/downloads/onnx") ;;
  *)
    printf '%s\n' "Refusing ONNX download destination outside repository workdir/downloads/onnx: ${ONNX_HOST_DIR}" >&2
    exit 1
    ;;
esac
TARGET_DIR="$WORKDIR_ROOT/downloads/onnx"
MODEL_FILE=all_MiniLM_L12_v2.onnx
MODEL_URL=${ONNX_MODEL_URL:-"https://adwc4pm.objectstorage.us-ashburn-1.oci.customer-oci.com/p/TtH6hL2y25EypZ0-rrczRZ1aXp7v1ONbRBfCiT-BDBN8WLKQ3lgyW6RxCfIFLdA6/n/adwc4pm/b/OML-ai-models/o/all_MiniLM_L12_v2_augmented.zip"}

MODEL_PATH="$TARGET_DIR/$MODEL_FILE"

if ! command -v curl >/dev/null 2>&1; then
  printf '%s\n' 'curl is required to download the ONNX model.' >&2
  exit 1
fi

if ! command -v unzip >/dev/null 2>&1; then
  printf '%s\n' 'unzip is required to extract the ONNX model archive.' >&2
  exit 1
fi

mkdir -p "$WORKDIR_ROOT"
WORKDIR_ROOT=$(CDPATH= cd -- "$WORKDIR_ROOT" && pwd -P)
if [ "$WORKDIR_ROOT" != "$REPO_ROOT/workdir" ]; then
  printf '%s\n' "Refusing repository workdir that resolves outside the repository: $WORKDIR_ROOT" >&2
  exit 1
fi
TARGET_DIR="$WORKDIR_ROOT/downloads/onnx"
mkdir -p "$TARGET_DIR"
TARGET_DIR=$(CDPATH= cd -- "$TARGET_DIR" && pwd -P)
if [ "$TARGET_DIR" != "$WORKDIR_ROOT/downloads/onnx" ]; then
  printf '%s\n' "Refusing to download outside repository workdir/downloads/onnx: $TARGET_DIR" >&2
  exit 1
fi
MODEL_PATH="$TARGET_DIR/$MODEL_FILE"

if [ -s "$MODEL_PATH" ]; then
  printf '%s\n' "ONNX model already exists: $MODEL_PATH"
  exit 0
fi

STAGING_DIR=$(mktemp -d "$TARGET_DIR/.onnx-download.XXXXXX")
trap 'rm -rf "$STAGING_DIR"' EXIT HUP INT TERM

ARCHIVE_PATH="$STAGING_DIR/model.zip"
printf '%s\n' "Downloading the public Oracle ONNX model under repository workdir..."
curl --fail --location --retry 3 --connect-timeout 20 --output "$ARCHIVE_PATH" "$MODEL_URL"

unzip -tq "$ARCHIVE_PATH"
unzip -j "$ARCHIVE_PATH" "$MODEL_FILE" -d "$STAGING_DIR"

if [ ! -s "$STAGING_DIR/$MODEL_FILE" ]; then
  printf '%s\n' "The archive did not contain a non-empty $MODEL_FILE file." >&2
  exit 1
fi

if [ -e "$MODEL_PATH" ]; then
  printf '%s\n' "Refusing to overwrite an ONNX model that appeared during the download: $MODEL_PATH" >&2
  exit 1
fi

mv "$STAGING_DIR/$MODEL_FILE" "$MODEL_PATH"
printf '%s\n' "ONNX model ready: $MODEL_PATH"
