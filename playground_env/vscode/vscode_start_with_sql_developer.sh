#!/bin/sh
set -eu

vsix_dir=/opt/oracle/vsix

case "$(uname -m)" in
  arm64|aarch64)
    package_arch=arm64
    ;;
  amd64|x86_64)
    package_arch=x64
    ;;
  *)
    echo "Unsupported VS Code container architecture: $(uname -m)" >&2
    exit 1
    ;;
esac

if [ ! -d "$vsix_dir" ]; then
  echo "Oracle SQL Developer VSIX directory is missing: $vsix_dir" >&2
  echo "Run vscode_download_sql_developer_vsix.sh before starting the vscode service." >&2
  exit 1
fi

selection_file="$vsix_dir/.selected-linux-$package_arch-vsix"
if [ ! -s "$selection_file" ]; then
  echo "No verified Oracle SQL Developer Linux $package_arch VSIX has been selected." >&2
  echo "Run vscode_download_sql_developer_vsix.sh before starting the vscode service." >&2
  exit 1
fi
vsix_filename=$(cat "$selection_file")
vsix_version=$(printf '%s\n' "$vsix_filename" | sed -nE "s/^sql-developer-linux-$package_arch-([0-9]+(\\.[0-9]+)+)\\.vsix$/\\1/p")
vsix_path="$vsix_dir/$vsix_filename"
if [ -z "$vsix_version" ] || [ ! -s "$vsix_path" ] || [ -L "$vsix_path" ]; then
  echo "The verified Oracle SQL Developer VSIX is missing or the selection is invalid." >&2
  exit 1
fi
installed_version=$(code-server --list-extensions --show-versions 2>/dev/null | awk -F@ 'tolower($1) == "oracle.sql-developer" { print $2; exit }')

if [ "$installed_version" != "$vsix_version" ]; then
  echo "Installing Oracle SQL Developer for VS Code ${vsix_version} from ${vsix_filename}."
  code-server --install-extension "$vsix_path" --force
else
  echo "Oracle SQL Developer for VS Code ${vsix_version} is already installed."
fi

# Keep the local assistant and its configuration inside the editor container.
continue_home="$HOME/.continue"
continue_storage="$HOME/.local/share/gendev/continue"
if [ ! -e "$continue_home" ] && [ ! -L "$continue_home" ]; then
  mkdir -p "$continue_storage"
  ln -s "$continue_storage" "$continue_home"
fi
if [ ! -e "$continue_home/config.yaml" ] && [ ! -L "$continue_home/config.yaml" ]; then
  mkdir -p "$continue_home"
  (set -C; cat > "$continue_home/config.yaml" <<'EOF'
name: Local Granite
version: 1.0.0
schema: v1
models:
  - name: Local Granite
    provider: openai
    model: ibm-granite/granite-4.1-3b-GGUF:Q4_K_M
    apiBase: http://llama:8080/v1
    roles:
      - chat
context:
  - provider: file
prompts:
  - uses: file:///home/coder/.continue/gendev-rename.md
EOF
  )
fi
if [ ! -e "$continue_home/gendev-rename.md" ] && [ ! -L "$continue_home/gendev-rename.md" ]; then
  (set -C; cat > "$continue_home/gendev-rename.md" <<'EOF'
---
name: gendev-rename
description: Propose an APEXlang application name change
invokable: true
---

Read the attached apex-gendev-ecosystem/application.apx. Change the application
name to APEX GenDev - Your Ecosystem and show the proposed change. Do not invent
files. Do not import the application or make other changes.
EOF
  )
fi

if ! code-server --list-extensions 2>/dev/null | grep -iq '^continue\.continue$'; then
  echo "Installing the Continue local assistant."
  code-server --install-extension continue.continue
fi

# Keep Cline alongside Continue so users can evaluate either assistant.
if ! code-server --list-extensions 2>/dev/null | grep -iq '^saoudrizwan\.claude-dev$'; then
  echo "Installing the Cline assistant for evaluation."
  code-server --install-extension saoudrizwan.claude-dev
fi

project_root=/home/coder/project
# Give the local assistant workspace-relative search guidance without replacing
# any rules already created by the user.
rules_dir="$project_root/.continue/rules"
if [ ! -L "$project_root/.continue" ] && [ ! -L "$rules_dir" ]; then
  mkdir -p "$rules_dir"
  if [ ! -e "$rules_dir/gendev-workspace.md" ] && [ ! -L "$rules_dir/gendev-workspace.md" ]; then
    (set -C; cat > "$rules_dir/gendev-workspace.md" <<'EOF'
---
name: Playground workspace
---

- Search recursively by filename (for example, **/application.apx) and use paths relative to the workspace root.
- If a search returns no results, list the workspace directories and try again before saying a file is missing.
- Read the existing file before proposing or applying changes. Never invent file contents.
- Work only within the playground workspace. Show changes for review and do not import an app unless asked.
EOF
    )
  fi
  if [ ! -e "$rules_dir/gendev-apexlang.md" ] && [ ! -L "$rules_dir/gendev-apexlang.md" ]; then
    (set -C; cat > "$rules_dir/gendev-apexlang.md" <<'EOF'
---
name: APEXlang basics
---

- For APEXlang work, inspect the matching APEX version in the application's .apex/apexlang.json.
- Basic Oracle references are under apexlang-references/apex-26.2-<commit>/apex/. Read the relevant app or page reference before editing; do not load the complete inventory into the prompt.
- This is a limited selection for app properties and blank pages, not the complete Oracle skill. Do not invent missing syntax; request the appropriate official reference for other components.
- Create new pages only with an unused page ID and filename, preserve existing content, and validate the application with SQLcl before any requested import.

A minimal blank-page starting point (replace 20 with an unused page number):

```apexlang
page 20 (
    name: New Page
)
```
EOF
    )
  fi
fi
sqlcl_resolver=/usr/local/bin/resolve_sqlcl.sh
if [ -f "$sqlcl_resolver" ]; then
  bundled_sqlcl=$(SQLCL_BIN= sh "$sqlcl_resolver" 2>/dev/null || true)
  if [ -n "$bundled_sqlcl" ] && [ -x "$bundled_sqlcl" ]; then
    export SQLCL_BIN="$bundled_sqlcl"
    export PATH="$(dirname "$bundled_sqlcl"):$PATH"
    echo "Bundled SQLcl is available in the VS Code terminal: $bundled_sqlcl"
  else
    echo "Warning: the SQL Developer extension was installed, but its bundled SQLcl executable was not located." >&2
  fi
fi

default_connection_setup=/usr/local/bin/ensure-default-connection.sh
if [ -f "$default_connection_setup" ]; then
  sh "$default_connection_setup"
fi

exec /usr/bin/entrypoint.sh --disable-workspace-trust --bind-addr 0.0.0.0:8080 "$project_root"
