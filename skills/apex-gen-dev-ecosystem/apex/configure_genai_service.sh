#!/usr/bin/env bash
set -Eeuo pipefail

# Configure the provider for a temporary APEXlang import and persist the API
# key only in the APEX credential store. The key is never written to tracked
# files and is excluded from the local installation log.

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_DIR="$(CDPATH= cd -- "$SCRIPT_DIR/../../.." && pwd)"
APP_SOURCE_DIR="${APEXLANG_SOURCE_DIR:-$REPO_DIR/workdir/projects/apex-gendev-ecosystem}"
SQLCL_BIN="${SQLCL_BIN:-}"
APP_ID="${APEX_APPLICATION_ID:-100}"
WORKSPACE="${APEX_WORKSPACE:-}"
SCHEMA="${APEX_SCHEMA:-GENDEV}"
CONNECTION="${SQLCL_CONNECT_STRING:-}"
WORK_DIR="${APEX_GENDEV_WORK_DIR:-$REPO_DIR/workdir/apex}"

die() {
  printf 'Error: %s\n' "$*" >&2
  exit 1
}

SQLCL_BIN="$(SQLCL_BIN="$SQLCL_BIN" sh "$SCRIPT_DIR/resolve_sqlcl.sh")" || die "SQLcl was not found. Run this from the VS Code terminal after the SQL Developer extension has been installed, or set SQLCL_BIN explicitly."

[[ -d "$APP_SOURCE_DIR" ]] || die "APEXlang source directory is missing: $APP_SOURCE_DIR"
[[ "$APP_ID" =~ ^[0-9]+$ ]] || die "APEX_APPLICATION_ID must be numeric."
[[ -n "$WORKSPACE" ]] || read -r -p "APEX workspace name: " WORKSPACE
[[ -n "$WORKSPACE" ]] || die "An APEX workspace is required."
[[ "$WORKSPACE" != *"'"* ]] || die "The APEX workspace name cannot contain a single quote."
[[ -n "$CONNECTION" ]] || die "Set SQLCL_CONNECT_STRING to a parsing-schema connection before running this script. Keep passwords out of shell history and logs."

# Check the target before asking for the provider secret. The application ID
# is intentionally not replaced without an explicit decision.
APP_STATUS="$("$SQLCL_BIN" -S "$CONNECTION" <<SQLCL
set heading off feedback off pagesize 0 verify off echo off serveroutput on
begin
    for r in (select application_name from apex_applications where application_id = $APP_ID) loop
        dbms_output.put_line('APEX_APP_EXISTS:' || r.application_name);
        return;
    end loop;
    dbms_output.put_line('APEX_APP_MISSING');
end;
/
exit
SQLCL
)"
if printf '%s\n' "$APP_STATUS" | rg -q '^APEX_APP_EXISTS:'; then
  APP_NAME="$(printf '%s\n' "$APP_STATUS" | sed -n 's/^APEX_APP_EXISTS://p' | tail -n 1)"
  printf 'Application ID %s already exists (%s).\n' "$APP_ID" "$APP_NAME"
  read -r -p "Update this existing application and replace its configured provider metadata? [y/N] " UPDATE_EXISTING
  [[ "$UPDATE_EXISTING" =~ ^[Yy]$ ]] || { printf '%s\n' "Cancelled."; exit 0; }
fi

printf '%s\n' "Select the provider for the APEX GenAI service:"
printf '%s\n' "  1) OpenAI"
printf '%s\n' "  2) Cohere"
printf '%s\n' "  3) Google Gemini"
printf '%s\n' "  4) OpenAI-compatible API"
printf '%s\n' "  5) OCI Generative AI (manual OCI credential setup)"
read -r -p "Provider [1-4, default 1]: " PROVIDER_CHOICE
PROVIDER_CHOICE="${PROVIDER_CHOICE:-1}"

case "$PROVIDER_CHOICE" in
  1)
    PROVIDER="openai"
    ENDPOINT="https://api.openai.com/v1"
    MODEL="gpt-4o-mini"
    CREDENTIAL_TYPE="httpHeader"
    CREDENTIAL_NAME="Authorization"
    KEY_PREFIX="Bearer "
    ;;
  2)
    PROVIDER="cohere"
    ENDPOINT="https://api.cohere.com/v2"
    MODEL="command-r-plus"
    CREDENTIAL_TYPE="httpHeader"
    CREDENTIAL_NAME="Authorization"
    KEY_PREFIX="Bearer "
    ;;
  3)
    PROVIDER="googleGemini"
    ENDPOINT="https://generativelanguage.googleapis.com"
    MODEL="gemini-2.0-flash"
    CREDENTIAL_TYPE="urlQueryString"
    CREDENTIAL_NAME="key"
    KEY_PREFIX=""
    ;;
  4)
    PROVIDER="genericOpenaiApiCompatible"
    read -r -p "OpenAI-compatible endpoint [https://api.openai.com/v1]: " ENDPOINT
    ENDPOINT="${ENDPOINT:-https://api.openai.com/v1}"
    read -r -p "Model [gpt-4o-mini]: " MODEL
    MODEL="${MODEL:-gpt-4o-mini}"
    CREDENTIAL_TYPE="httpHeader"
    CREDENTIAL_NAME="Authorization"
    KEY_PREFIX="Bearer "
    ;;
  5)
    die "OCI Generative AI needs OCI tenancy, user, fingerprint, private key, and region details. Configure that service in APEX Workspace Utilities > Generative AI, then rerun the app import without this API-key script."
    ;;
  *)
    die "Unknown provider selection: $PROVIDER_CHOICE"
    ;;
esac

if [[ "$ENDPOINT" == *'|'* || "$ENDPOINT" == *'&'* || "$ENDPOINT" == *'\\'* || "$ENDPOINT" == *'"'* ]]; then
  die "The endpoint contains characters that cannot be safely applied to the temporary APEXlang copy."
fi
if [[ "$MODEL" == *'|'* || "$MODEL" == *'&'* || "$MODEL" == *'\\'* || "$MODEL" == *'"'* ]]; then
  die "The model name contains characters that cannot be safely applied to the temporary APEXlang copy."
fi

read -r -s -p "API key for $PROVIDER (input is hidden): " API_KEY
printf '\n'
[[ -n "$API_KEY" ]] || die "An API key is required for $PROVIDER."

printf '%s\n' "Planned actions:"
printf '  provider: %s\n  model: %s\n  endpoint: %s\n  workspace: %s\n  schema: %s\n  application ID: %s\n' "$PROVIDER" "$MODEL" "$ENDPOINT" "$WORKSPACE" "$SCHEMA" "$APP_ID"
printf '%s\n' "The API key will be stored in the APEX credential store and will not be written to the repository or log."
read -r -p "Continue and import/update the application and set this provider credential? [y/N] " CONFIRM
[[ "$CONFIRM" =~ ^[Yy]$ ]] || { printf '%s\n' "Cancelled."; exit 0; }

mkdir -p "$WORK_DIR"
TEMP_ROOT="$(mktemp -d "$WORK_DIR/configure-XXXXXX")"
SECRET_SQL="$TEMP_ROOT/credentials.sql"
TEMP_APP="$TEMP_ROOT/app"
cleanup() {
  unset API_KEY
  if [[ -n "${TEMP_ROOT:-}" && -d "$TEMP_ROOT" ]]; then
    rm -rf -- "$TEMP_ROOT"
  fi
}
trap cleanup EXIT HUP INT TERM

cp -R "$APP_SOURCE_DIR/.apex" "$APP_SOURCE_DIR/application.apx" "$APP_SOURCE_DIR/deployments" "$APP_SOURCE_DIR/pages" "$APP_SOURCE_DIR/shared-components" "$TEMP_APP/"

# Only non-secret provider metadata is patched into the temporary import.
sed -i.bak \
  -e "s|provider: openai|provider: $PROVIDER|" \
  -e "s|url: \"https://api.openai.com/v1\"|url: \"$ENDPOINT\"|" \
  -e "s|modelName: \"gpt-4o-mini\"|modelName: \"$MODEL\"|" \
  -e "s|type: httpHeader|type: $CREDENTIAL_TYPE|" \
  -e "s|credentialName: \"Authorization\"|credentialName: \"$CREDENTIAL_NAME\"|" \
  "$TEMP_APP/shared-components/ai-services.apx"
rm -f "$TEMP_APP/shared-components/ai-services.apx.bak"

# Base64 keeps quotes and special characters in the key out of the temporary
# SQL source. The temporary source is deleted by cleanup() on every exit path.
SECRET_VALUE="${KEY_PREFIX}${API_KEY}"
SECRET_B64="$(printf '%s' "$SECRET_VALUE" | base64 | tr -d '\n')"
cat > "$SECRET_SQL" <<SQL
set echo off
set termout off
begin
    apex_util.set_workspace(p_workspace => '$WORKSPACE');
    apex_credential.set_persistent_credentials(
        p_credential_static_id => 'GENDEV_AI_CREDENTIAL',
        p_key                  => '$CREDENTIAL_NAME',
        p_value                => utl_raw.cast_to_varchar2(
                                     utl_encode.base64_decode(utl_raw.cast_to_raw('$SECRET_B64'))
                                   )
    );
end;
/
set termout on
set echo on
exit
SQL

"$SQLCL_BIN" -S "$CONNECTION" <<SQLCL
whenever sqlerror exit sql.sqlcode
apex import -input "$TEMP_APP" -workspace "$WORKSPACE" -schema "$SCHEMA" -id "$APP_ID"
@"$SECRET_SQL"
exit
SQLCL

printf '%s\n' "APEX GenAI service configured for $PROVIDER. The API key was not retained locally."
