#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(CDPATH= cd -- "$script_dir/../../.." && pwd)
workdir_root="$repo_root/workdir"
download_page=https://www.oracle.com/database/sqldeveloper/vscode/download/
case "${SQLDEV_VSIX_DIR:-./workdir/downloads/vscode}" in
  ./workdir/downloads/vscode|workdir/downloads/vscode|"$repo_root/workdir/downloads/vscode") ;;
  *)
    echo "Refusing VSIX download destination outside repository workdir/downloads/vscode: ${SQLDEV_VSIX_DIR}" >&2
    exit 1
    ;;
esac
target_dir="$workdir_root/downloads/vscode"
requested_arch=${SQLDEV_CONTAINER_ARCH:-$(uname -m)}

case "$requested_arch" in
  arm64|aarch64)
    package_arch=arm64
    ;;
  amd64|x86_64|x64)
    package_arch=x64
    ;;
  *)
    echo "Unsupported SQL Developer container architecture: $requested_arch" >&2
    echo "Use SQLDEV_CONTAINER_ARCH=arm64 or SQLDEV_CONTAINER_ARCH=x64." >&2
    exit 1
    ;;
esac

repo_root=$(CDPATH= cd -- "$repo_root" && pwd -P)
workdir_root="$repo_root/workdir"
mkdir -p "$workdir_root"
workdir_root=$(CDPATH= cd -- "$workdir_root" && pwd -P)
if [ "$workdir_root" != "$repo_root/workdir" ]; then
  echo "Refusing repository workdir that resolves outside the repository: $workdir_root" >&2
  exit 1
fi
target_dir="$workdir_root/downloads/vscode"
mkdir -p "$target_dir"
target_dir=$(CDPATH= cd -- "$target_dir" && pwd -P)
if [ "$target_dir" != "$workdir_root/downloads/vscode" ]; then
  echo "Refusing VSIX download outside repository workdir/downloads/vscode: $target_dir" >&2
  exit 1
fi

page_file="$target_dir/.oracle-sql-developer-download-page.$$"
temp_file=""
trap 'rm -f "$page_file"' EXIT HUP INT TERM

curl -fsSL --retry 3 --connect-timeout 30 "$download_page" --output "$page_file"

metadata=$(python3 - "$page_file" "$package_arch" <<'PY'
import re
import sys

page_path, package_arch = sys.argv[1:]
page = open(page_path, encoding="utf-8").read()
pattern = re.compile(
    r"https://download\.oracle\.com/[^\"']*"
    rf"sql-developer-linux-{re.escape(package_arch)}-([0-9][0-9.]*)\.vsix"
)
match = pattern.search(page)
if not match:
    raise SystemExit(f"No public Oracle SQL Developer Linux {package_arch} VSIX was found.")

url = match.group(0)
filename = url.rsplit("/", 1)[-1]
window = page[match.start():match.start() + 5000]
checksum_match = re.search(r"(?<![0-9a-f])([0-9a-f]{64})(?![0-9a-f])", window, re.I)
if not checksum_match:
    raise SystemExit(f"No SHA-256 checksum was found for {filename}.")

print("|".join((url, match.group(1), checksum_match.group(1).lower(), filename)))
PY
)

old_ifs=$IFS
IFS='|'
set -- $metadata
IFS=$old_ifs
download_url=$1
version=$2
expected_checksum=$3
filename=$4
target_file="$target_dir/$filename"

checksum_for() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  else
    shasum -a 256 "$1" | awk '{print $1}'
  fi
}

verify_vsix() {
  actual_checksum=$(checksum_for "$1")
  if [ "$actual_checksum" != "$expected_checksum" ]; then
    echo "Checksum mismatch for $1" >&2
    echo "Expected: $expected_checksum" >&2
    echo "Actual:   $actual_checksum" >&2
    return 1
  fi
  python3 - "$1" <<'PY'
import sys
import zipfile

with zipfile.ZipFile(sys.argv[1]) as archive:
    if archive.testzip() is not None:
        raise SystemExit("The downloaded VSIX contains a corrupt ZIP member.")
PY
}

if [ -f "$target_file" ]; then
  if verify_vsix "$target_file"; then
    echo "Oracle SQL Developer for VS Code $version is already available: $target_file"
    exit 0
  fi
  echo "Refusing to overwrite an existing VSIX with a different checksum: $target_file" >&2
  echo "Move it aside or choose another SQLDEV_VSIX_DIR before retrying." >&2
  exit 2
fi

temp_file="$target_dir/.${filename}.$$.part"
if [ -e "$temp_file" ]; then
  echo "Refusing to overwrite an existing temporary download: $temp_file" >&2
  exit 2
fi

echo "Downloading Oracle SQL Developer for VS Code $version ($package_arch) to $target_file"
curl -fL --retry 3 --connect-timeout 30 "$download_url" --output "$temp_file"

if ! verify_vsix "$temp_file"; then
  echo "The incomplete or invalid download was preserved at $temp_file" >&2
  exit 1
fi

if [ -e "$target_file" ]; then
  echo "Refusing to overwrite a file created during the download: $target_file" >&2
  exit 2
fi

mv "$temp_file" "$target_file"
echo "Verified Oracle SQL Developer for VS Code $version: $target_file"
