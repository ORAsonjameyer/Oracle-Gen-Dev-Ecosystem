#!/usr/bin/env python3
"""Refresh the VS Code how-to's login block from playground settings."""

import os
from pathlib import Path
import re
import sys


def read_env(path: Path) -> dict[str, str]:
    values: dict[str, str] = {}
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        values[key.strip()] = value.strip().strip("\"'")
    return values


def md(value: str) -> str:
    return value.replace("\\", "\\\\").replace("|", "\\|").replace("`", "\\`").replace("\n", " ")


def main() -> int:
    if len(sys.argv) != 4:
        print("Usage: env/env_render_playground_guide.py <guide> <workspace-guide> <env-file>", file=sys.stderr)
        return 2

    guide_path, local_path, env_path = map(Path, sys.argv[1:])
    guide = guide_path.read_text(encoding="utf-8")
    local_path.parent.mkdir(parents=True, exist_ok=True)
    local = local_path.read_text(encoding="utf-8") if local_path.exists() else guide
    env = read_env(env_path)

    start = "<!-- PLAYGROUND_LOGIN_DETAILS_START -->"
    end = "<!-- PLAYGROUND_LOGIN_DETAILS_END -->"
    block_start = guide.index(start) + len(start)
    block_end = guide.index(end, block_start)
    template_block = guide[block_start:block_end]
    local_start = local.find(start)
    local_end = local.find(end, local_start + len(start)) if local_start >= 0 else -1

    vscode_port = env.get("VSCODE_HOST_PORT", "8443")
    apex_port = env.get("HOST_PORT", "8181")
    codespace = os.environ.get("CODESPACE_NAME", "")
    forwarding_domain = os.environ.get("GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN", "")
    if (os.environ.get("CODESPACES") == "true"
            and re.fullmatch(r"[a-z0-9-]+", codespace)
            and re.fullmatch(r"[a-z0-9-]+(?:\.[a-z0-9-]+)+", forwarding_domain)):
        vscode_url = f"https://{codespace}-{vscode_port}.{forwarding_domain}"
        apex_url = f"https://{codespace}-{apex_port}.{forwarding_domain}"
    else:
        vscode_url = f"http://localhost:{vscode_port}"
        apex_url = f"http://localhost:{apex_port}"
    db_port = env.get("DB_HOST_PORT", "1521")
    db_user = env.get("APP_USER", "GENDEV")
    playground_password = md(env.get("PLAYGROUND_PASSWORD", "ChangeMe_VSCode_12345"))
    if playground_password != "ChangeMe_VSCode_12345":
        print("This non-production playground requires its documented shared password.", file=sys.stderr)
        return 1

    rendered = f"""

| Service | User / workspace | Connection details | Password |
|---|---|---|---|
| VS Code | `coder` | <{vscode_url}/?folder=/home/coder/project> | `{playground_password}` |
| APEX GenDev workspace and app | `GENDEV` in workspace `GENDEV` | Builder: <{apex_url}/ords/f?p=4550:1>; app: <{apex_url}/ords/r/gendev/apex-gendev-ecosystem/home> | `{playground_password}` |
| Oracle SQL Developer | `{md(db_user)}` | `oraclefree:1521/FREEPDB1` inside VS Code; `127.0.0.1:{db_port}/FREEPDB1` from the host | `{playground_password}`; VS Code stores it in the protected DBTools store |
| Oracle Database administrator | `SYS AS SYSDBA` | `oraclefree:1521/FREEPDB1` inside VS Code; `127.0.0.1:{db_port}/FREEPDB1` from the host | `{playground_password}` |

This non-production playground uses the same shared password for every listed login: `{playground_password}`. Never use or reuse this password in production.

The APEX workspace login is `GENDEV`, matching the database username. APEX and database credentials are separate account records even though they use the same username and shared playground password.

The Playground app belongs in the `GENDEV` APEX workspace, mapped to the `GENDEV` parsing schema. Setup creates that workspace and mapping if they are missing. Import the app while connected as the database user `GENDEV`.
"""

    if local_start >= 0 and local_end >= 0:
        local = local[:local_start + len(start)] + rendered + local[local_end:]
    else:
        section_start = guide.rfind("\n## ", 0, block_start) + 1
        section = guide[section_start:block_end + len(end)]
        section = section.replace(template_block, rendered, 1)
        heading = section.splitlines()[0]
        if heading in local:
            position = local.index(heading)
            next_section = local.find("\n## ", position + len(heading))
            next_section = len(local) if next_section < 0 else next_section
            local = local[:position] + section + "\n" + local[next_section:]
        else:
            local = local.rstrip() + "\n\n" + section + "\n"

    local_path.write_text(local, encoding="utf-8")
    local_path.chmod(0o644)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
