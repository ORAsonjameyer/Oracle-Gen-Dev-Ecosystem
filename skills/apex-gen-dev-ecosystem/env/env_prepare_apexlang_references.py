#!/usr/bin/env python3
"""Stage a small, release-matched selection of Oracle APEXlang references."""

import hashlib
import json
import os
from pathlib import Path
import re
import sys
import tempfile
import urllib.request
import xml.etree.ElementTree as ET

ROOT = Path(sys.argv[1]).resolve()
VERSION = sys.argv[2]
if VERSION != "26.2":
    sys.exit("No tested APEXlang reference selection for this APEX version.")

workspace = ROOT / "workdir" / "projects"
for path in (ROOT / "workdir", workspace, workspace / "apexlang-references"):
    if path.is_symlink():
        sys.exit(f"Refusing symbolic-link destination: {path}")
target = workspace / "apexlang-references"
target.mkdir(parents=True, exist_ok=True)

def get(url):
    request = urllib.request.Request(url, headers={"User-Agent": "APEX-GenDev-Playground"})
    with urllib.request.urlopen(request, timeout=60) as response:
        data = response.read(2_000_001)
    if not data or len(data) > 2_000_000:
        raise ValueError(f"Invalid reference size: {url}")
    return data

feed = ET.fromstring(get("https://github.com/oracle/skills/commits/main.atom"))
entry = feed.find("{http://www.w3.org/2005/Atom}entry/{http://www.w3.org/2005/Atom}id")
match = re.search(r"/([0-9a-f]{40})$", entry.text if entry is not None else "")
if not match:
    sys.exit("Could not determine the current Oracle Skills revision.")
revision = match.group(1)
files = (
    "LICENSE.txt",
    "apex/SKILL.md",
    "apex/apexlang-router/SKILL.md",
    "apex/apexlang-26-2-inventory/SKILL.md",
    "apex/apexlang-26-2-inventory/assets/app/app.md",
    "apex/apexlang-26-2-inventory/assets/app/page/page.md",
    "apex/apexlang-compile/SKILL.md",
)
destination = target / f"apex-26.2-{revision}"
if destination.exists() or destination.is_symlink():
    if destination.is_symlink():
        sys.exit(f"Refusing symbolic-link snapshot: {destination}")
    try:
        manifest = json.loads((destination / "manifest.json").read_text())
        if manifest["commit"] != revision or set(manifest["sha256"]) != set(files):
            raise ValueError("unexpected manifest")
        for path in files:
            item = destination / path
            if item.is_symlink() or hashlib.sha256(item.read_bytes()).hexdigest() != manifest["sha256"][path]:
                raise ValueError(f"reference mismatch: {path}")
    except (OSError, KeyError, ValueError) as exc:
        sys.exit(f"Existing reference snapshot was preserved but cannot be verified: {destination}: {exc}")
    print(f"APEXlang basic references already available: {destination} | Oracle Skills commit {revision}")
    sys.exit(0)

with tempfile.TemporaryDirectory(prefix=".apexlang-stage-", dir=target) as tmp:
    stage = Path(tmp) / "snapshot"
    stage.mkdir()
    hashes = {}
    for path in files:
        data = get(f"https://raw.githubusercontent.com/oracle/skills/{revision}/{path}")
        if path.endswith("inventory/SKILL.md") and b"APEX Version: 26.2" not in data:
            raise ValueError("Oracle inventory does not declare APEX 26.2.")
        out = stage / path
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(data)
        hashes[path] = hashlib.sha256(data).hexdigest()
    (stage / "manifest.json").write_text(json.dumps({
        "source": "https://github.com/oracle/skills", "commit": revision,
        "apexVersion": VERSION, "selection": "basic app, page and validation references; not the complete Oracle skill",
        "sha256": hashes,
    }, indent=2) + "\n")
    os.rename(stage, destination)
print(f"APEXlang basic references ready: {destination} | Oracle Skills commit {revision} | {sum(p.stat().st_size for p in destination.rglob('*') if p.is_file())} bytes")
