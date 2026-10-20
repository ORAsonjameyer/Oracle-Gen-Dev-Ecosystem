#!/usr/bin/env python3
"""Refresh the ignored VS Code how-to's local login block without exposing secrets."""

from pathlib import Path
import os
import secrets
import string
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


def existing_workspace_password(local: str) -> str:
    for line in local.splitlines():
        if line.startswith("| APEX GenDev workspace and app |"):
            cells = [cell.strip() for cell in line.strip("|").split("|")]
            if len(cells) >= 4:
                value = cells[3].strip()
                if len(value) >= 2 and value[0] == "`" and value[-1] == "`":
                    return value[1:-1]
    return "[not configured]"


def main() -> int:
    if len(sys.argv) == 2 and sys.argv[1] == "--new-workspace-password":
        alphabet = string.ascii_letters + string.digits + "_-"
        while True:
            password = "".join(secrets.choice(alphabet) for _ in range(32))
            if (any(c.isupper() for c in password) and any(c.islower() for c in password)
                    and any(c.isdigit() for c in password) and any(c in "_-" for c in password)):
                print(password)
                return 0

    if len(sys.argv) != 4:
        print("Usage: render-playground-howto.py <guide> <workspace-guide> <env-file>", file=sys.stderr)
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
    db_port = env.get("DB_HOST_PORT", "1521")
    db_user = env.get("APP_USER", "GENDEV")
    oracle_password = md(env.get("ORACLE_PASSWORD", "[not configured]"))
    vscode_password = md(env.get("VSCODE_PASSWORD", "[not configured]"))
    db_password = md(env.get("APP_USER_PASSWORD", "[not configured]"))
    apex_password = md(env.get("APEX_ADMIN_PASSWORD", "oracle (initial ORDS image password)"))
    raw_workspace_password = os.environ.get("APEX_WORKSPACE_ADMIN_PASSWORD", "").strip()
    workspace_password = md(raw_workspace_password or existing_workspace_password(local))

    rendered = f"""

| Service | User / workspace | Connection details | Password |
|---|---|---|---|
| VS Code | `coder` | <http://localhost:{vscode_port}> | `{vscode_password}` |
| APEX Builder | `ADMIN` in workspace `INTERNAL` | <http://localhost:{apex_port}/ords/f?p=4550:1> | `{apex_password}` |
| APEX GenDev workspace and app | `GENDEV_ADMIN` in workspace `GENDEV` | Builder: <http://localhost:{apex_port}/ords/f?p=4550:1>; app: <http://localhost:{apex_port}/ords/r/gendev/apex-gendev-ecosystem/home> | `{workspace_password}` |
| Oracle SQL Developer | `{md(db_user)}` | `oraclefree:1521/FREEPDB1` inside VS Code; `127.0.0.1:{db_port}/FREEPDB1` from the host | `{db_password}`; VS Code stores it in the protected DBTools store |
| Oracle Database administrator | `SYS AS SYSDBA` | `oraclefree:1521/FREEPDB1` inside VS Code; `127.0.0.1:{db_port}/FREEPDB1` from the host | `{oracle_password}` |

This local guide contains the configured passwords so users of this shared VS Code playground can connect immediately. The file is under the Git-ignored `workdir/projects/`; do not copy it into the repository or installation logs.

The ORDS image uses `oracle` as the initial `ADMIN` password in the `INTERNAL` workspace. If APEX rejects it under the current password policy, set a compliant password through APEX Administration Services. The separate `GENDEV_ADMIN` account is the workspace developer login for the playground app.

The Playground app belongs only in the `GENDEV` APEX workspace, mapped to the `GENDEV` parsing schema. Setup creates that workspace and mapping if they are missing. Import the app while connected as the database user `GENDEV`; never import it into the `SYS` schema or the `INTERNAL` workspace. The workspace name is `GENDEV` without an underscore; do not create or use `GEN_DEV`.
"""

    if local_start >= 0 and local_end >= 0:
        local = local[:local_start + len(start)] + rendered + local[local_end:]
    else:
        section = guide[guide.rfind("## Sign-in and connection details", 0, block_start):block_end + len(end)]
        section = section.replace(template_block, rendered, 1)
        anchor = "## Useful SQL"
        if anchor not in local:
            print(f"Cannot place login details: {anchor} heading is missing from {local_path}", file=sys.stderr)
            return 1
        if "## Sign-in and connection details" in local:
            before, remainder = local.split("## Sign-in and connection details", 1)
            _, after = remainder.split(anchor, 1)
            local = before + section + "\n\n" + anchor + after
        else:
            local = local.replace(anchor, section + "\n\n" + anchor, 1)

    local_path.write_text(local, encoding="utf-8")
    local_path.chmod(0o644)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
