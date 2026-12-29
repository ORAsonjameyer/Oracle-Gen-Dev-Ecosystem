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

# Use Cline for new setups. Existing Continue installations and data are kept.
cline_home="$HOME/.cline"
if [ ! -e "$cline_home" ] && [ ! -L "$cline_home" ]; then
  mkdir -p "$HOME/.local/share/gendev/cline"
  ln -s "$HOME/.local/share/gendev/cline" "$cline_home"
  # Cline's provider settings are separate from APEX and contain no secret
  # for the local endpoint. Never replace an existing user's configuration.
  cline_settings="$cline_home/data/settings"
  if [ ! -e "$cline_settings/providers.json" ] && [ ! -L "$cline_settings/providers.json" ] && [ ! -L "$cline_home/data" ] && [ ! -L "$cline_settings" ]; then
    mkdir -p "$cline_settings"
    (umask 077; set -C; cat > "$cline_settings/providers.json" <<'EOF'
{
  "version": 1,
  "lastUsedProvider": "openai-compatible",
  "modes": {},
  "providers": {
    "openai-compatible": {
      "settings": {
        "provider": "openai-compatible",
        "baseUrl": "http://llama:8080/v1",
        "model": "Qwen/Qwen3-8B-GGUF:Q4_K_M",
        "apiKey": "local"
      },
      "tokenSource": "manual"
    }
  }
}
EOF
    )
    # Cline requires a non-empty key in its OpenAI-compatible onboarding,
    # although the local server does not authenticate. This is a placeholder,
    # not a credential. Configure both modes and skip the completed wizard.
    if [ ! -e "$cline_home/data/globalState.json" ] && [ ! -L "$cline_home/data/globalState.json" ]; then
      (umask 077; set -C; cat > "$cline_home/data/globalState.json" <<'EOF'
{
  "welcomeViewCompleted": true,
  "planModeApiProvider": "openai",
  "actModeApiProvider": "openai",
  "openAiBaseUrl": "http://llama:8080/v1",
  "planModeOpenAiModelId": "Qwen/Qwen3-8B-GGUF:Q4_K_M",
  "actModeOpenAiModelId": "Qwen/Qwen3-8B-GGUF:Q4_K_M",
  "planModeOpenAiModelInfo": {"contextWindow": 32768, "supportsImages": false, "supportsPromptCache": false, "inputPrice": 0, "outputPrice": 0, "temperature": 0, "name": "Qwen/Qwen3-8B-GGUF:Q4_K_M"},
  "actModeOpenAiModelInfo": {"contextWindow": 32768, "supportsImages": false, "supportsPromptCache": false, "inputPrice": 0, "outputPrice": 0, "temperature": 0, "name": "Qwen/Qwen3-8B-GGUF:Q4_K_M"}
}
EOF
      )
    fi
    if [ ! -e "$cline_home/data/secrets.json" ] && [ ! -L "$cline_home/data/secrets.json" ]; then
      (umask 077; set -C; cat > "$cline_home/data/secrets.json" <<'EOF'
{"openAiApiKey":"local"}
EOF
      )
    fi
  fi
fi
if ! code-server --list-extensions 2>/dev/null | grep -iq '^saoudrizwan\.claude-dev$'; then
  echo "Installing the Cline assistant."
  code-server --install-extension saoudrizwan.claude-dev
fi

project_root=/home/coder/project
# A project skill is discoverable by Cline; the small Oracle reference files
# remain separate and are read only when the task needs them.
skill_root="$project_root/.cline/skills/apexlang-basics"
if [ ! -L "$project_root/.cline" ] && [ ! -L "$project_root/.cline/skills" ] && [ ! -L "$skill_root" ]; then
  mkdir -p "$skill_root"
  if [ ! -e "$skill_root/SKILL.md" ] && [ ! -L "$skill_root/SKILL.md" ]; then
    (set -C; cat > "$skill_root/SKILL.md" <<'EOF'
---
name: apexlang-basics
description: Work with Oracle APEXlang .apx applications and blank pages, including changing an application name, creating a blank page, and validating source with SQLcl. Use for APEXlang application changes in this playground.
---

# APEXlang basics for the playground

- Work within `/home/coder/project`. Find and read the existing `.apx` file before editing it. Never invent file contents or create a replacement for an existing file.
- The example app is `apex-gendev-ecosystem/application.apx`. To rename the app, change the value of its top-level `name` property; do not rename the file, the `app` identifier, or the logo text unless explicitly requested.
- For application properties or a blank page, read the matching reference under `apexlang-references/apex-26.2-*/apex/apexlang-26-2-inventory/assets/`: `app/app.md` or `app/page/page.md`. Use the version recorded in the app's `.apex/apexlang.json`.
- For a new blank page, choose an unused page ID and filename and follow the existing app's APEXlang conventions. Preserve existing pages.
- Show the smallest proposed change for review. Validate the complete source using SQLcl before any requested import. Never import or change database contents unless asked.
- These are focused references, not the complete Oracle APEXlang skill. For other components, obtain the appropriate official reference before using unfamiliar syntax.
EOF
    )
  fi
fi
# Give the local assistant workspace-relative search guidance without replacing
# any rules already created by the user.
rules_dir="$project_root/.clinerules"
if [ ! -L "$rules_dir" ]; then
  mkdir -p "$rules_dir"
  if [ ! -e "$rules_dir/gendev-skill.md" ] && [ ! -L "$rules_dir/gendev-skill.md" ]; then
    (set -C; cat > "$rules_dir/gendev-skill.md" <<'EOF'
For any Oracle APEXlang or `.apx` task, invoke the `apexlang-basics` skill before editing. Read the existing file and relevant reference; never replace the file with a placeholder or rename it when asked to change the application name.
EOF
    )
  fi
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
