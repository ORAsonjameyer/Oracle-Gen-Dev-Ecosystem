#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "${APEX_GENDEV_INSTALL_ROOT:-$SCRIPT_DIR/../..}" && pwd -P)
cd "$REPO_ROOT"
LOG_FILE=
SELECTED_FILES=
FILE_MODE=0
INSTALLATION_CHECK=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --installation-check)
      INSTALLATION_CHECK=1
      shift
      ;;
    --log)
      [ "$#" -ge 2 ] && [ -z "$LOG_FILE" ] || {
        echo "Usage: $0 [--installation-check | --files <relative .apx paths...>] [--log <install-log>]" >&2
        exit 2
      }
      LOG_FILE=$2
      shift 2
      ;;
    --files)
      [ "$FILE_MODE" -eq 0 ] || {
        echo "Usage: $0 [--installation-check | --files <relative .apx paths...>] [--log <install-log>]" >&2
        exit 2
      }
      FILE_MODE=1
      shift
      FILE_COUNT=0
      while [ "$#" -gt 0 ]; do
        case "$1" in
          --*) break ;;
        esac
        case "$1" in
          /*|..|../*|*/../*|*/..|-*|*[^A-Za-z0-9_./-]*)
            echo "Invalid APEXlang file path: $1" >&2
            exit 2
            ;;
          *.apx) ;;
          *) echo "Selected import paths must end in .apx: $1" >&2; exit 2 ;;
        esac
        [ -f "$REPO_ROOT/workdir/projects/apex-gendev-ecosystem/$1" ] && [ ! -L "$REPO_ROOT/workdir/projects/apex-gendev-ecosystem/$1" ] || {
          echo "Selected APEXlang file does not exist as a regular file in the canonical app: $1" >&2
          exit 2
        }
        if [ -n "$SELECTED_FILES" ]; then
          SELECTED_FILES="$SELECTED_FILES $1"
        else
          SELECTED_FILES=$1
        fi
        FILE_COUNT=$((FILE_COUNT + 1))
        shift
      done
      [ "$FILE_COUNT" -gt 0 ] || {
        echo "--files requires one or more paths relative to the canonical app directory." >&2
        exit 2
      }
      ;;
    *)
      echo "Usage: $0 [--installation-check | --files <relative .apx paths...>] [--log <install-log>]" >&2
      exit 2
      ;;
  esac
done
if [ "$INSTALLATION_CHECK" -eq 1 ] && [ "$FILE_MODE" -eq 1 ]; then
  echo "The installation check requires a full app import, not --files." >&2
  exit 2
fi
apex_verify_application() {
  if [ -n "$LOG_FILE" ]; then
    python3 "$SCRIPT_DIR/apex/apex_verify_application.py" "$@" --log "$LOG_FILE"
  else
    python3 "$SCRIPT_DIR/apex/apex_verify_application.py" "$@"
  fi
}

apex_verify_application --source-only

SOURCE_DIR=/home/coder/project/apex-gendev-ecosystem
SQLCL_RESOLVER=/usr/local/bin/resolve_sqlcl.sh
APEX_HOST_DIR=$(sh "$SCRIPT_DIR/env/env_resolve_apex_runtime_dir.sh")
export APEX_HOST_DIR

compose() { sh "$SCRIPT_DIR/env/env_run_compose.sh" --apex-dir "$APEX_HOST_DIR" "$@"; }

SQLCL_BIN=$(compose exec -T vscode sh "$SQLCL_RESOLVER")
compose exec -T vscode test -x "$SQLCL_BIN"

if [ "$FILE_MODE" -eq 1 ]; then
  echo "Validating the canonical APEX application and importing selected files: $SELECTED_FILES"
else
  echo "Validating and importing the canonical APEX application"
fi
TARGET_CHECK=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "select case when user='GENDEV' and exists (select 1 from apex_workspace_schemas where workspace_name='GENDEV' and schema='GENDEV') then 'GENDEV_TARGET_READY' else 'WRONG_APEX_TARGET' end from dual")
case "$TARGET_CHECK" in
  *GENDEV_TARGET_READY*) ;;
  *)
    echo "Refusing the APEX import: the GENDEV database account or its GENDEV workspace mapping is not active." >&2
    exit 1
    ;;
esac

MODEL_CHECK=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "select case when count(*)=1 then 'ONNX_MODEL_READY' else 'ONNX_MODEL_MISSING' end from all_mining_models where owner='GENDEV' and model_name='ALL_MINILM_L12_V2'")
printf '%s\n' "$MODEL_CHECK"
printf '%s\n' "$MODEL_CHECK" | grep -q 'ONNX_MODEL_READY' || {
  echo "Refusing the APEX import: GENDEV.ALL_MINILM_L12_V2 is not installed." >&2
  exit 1
}

VALIDATION_OUTPUT=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "apex validate -input $SOURCE_DIR")
printf '%s\n' "$VALIDATION_OUTPUT"
printf '%s\n' "$VALIDATION_OUTPUT" | grep -Eq '^Validation successful\.$' || {
  echo "APEXlang validation did not report success; refusing to import." >&2
  exit 1
}

# A previous name for this same application is allowed only when the target
# workspace/schema, defining pages, search configuration, and RAG agent match.
EXISTING_APP=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "select case when count(*)=0 then 'APP_ID_AVAILABLE' when count(case when workspace='GENDEV' and owner='GENDEV' and (application_name='APEX GenDev Ecosystem' and alias='APEX-GENDEV-ECOSYSTEM' or (select count(*) from apex_application_pages p where p.application_id=a.application_id and ((p.page_id=2 and p.page_alias='KNOWLEDGE-SOURCES') or (p.page_id=3 and p.page_alias='INSERT-KNOWLEDGE-DOCUMENT') or (p.page_id=6 and p.page_alias='VECTOR-SEARCH') or (p.page_id=7 and p.page_alias='RAG-SEARCH')))=4 and (select count(*) from apex_appl_search_configs c where c.application_id=a.application_id and c.table_name='KNOWLEDGE_SEARCH' and c.label='Vector-Search')=1 and (select count(*) from apex_appl_ai_agents g where g.application_id=a.application_id and g.agent_static_id='rag-example')=1) then 1 end)=1 then 'CANONICAL_APP_TARGET' else 'APP_ID_CONFLICT' end from apex_applications a where application_id=100")
case "$EXISTING_APP" in
  *APP_ID_AVAILABLE*|*CANONICAL_APP_TARGET*) ;;
  *) echo "Application ID 100 is occupied by a different app; preserved it and stopped." >&2; exit 1 ;;
esac

# Never recreate DOC_CHUNKS or DOCUMENTATION_TAB on an existing schema.
PREFLIGHT=$(python3 "$SCRIPT_DIR/apex/apex_supporting_preflight.py")
printf '%s\n' "$PREFLIGHT"
case "$PREFLIGHT" in
  *SUPPORTING_OBJECT_INVENTORY_ABSENT*)
    [ "$FILE_MODE" -eq 0 ] || { echo "Selected-file import requires existing supporting objects." >&2; exit 1; }
    SCHEMA_OUTPUT=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' <<SQL
WHENEVER OSERROR EXIT FAILURE
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET DEFINE OFF
SET SQLBLANKLINES ON
@$SOURCE_DIR/supporting-objects/install-scripts/install.sql
EXIT
SQL
)
    printf '%s\n' "$SCHEMA_OUTPUT"
    python3 "$SCRIPT_DIR/apex/apex_supporting_preflight.py"
    ;;
  *SUPPORTING_OBJECT_INVENTORY_PRESENT*) ;;
  *) echo "Supporting-object preflight produced no inventory result." >&2; exit 1 ;;
esac


if [ "$FILE_MODE" -eq 1 ]; then
  IMPORT_OUTPUT=$(compose exec -T -w "$SOURCE_DIR" vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
    -e "apex import -files $SELECTED_FILES")
else
  IMPORT_OUTPUT=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
    -e "apex import -input $SOURCE_DIR")
fi
printf '%s\n' "$IMPORT_OUTPUT"
printf '%s\n' "$IMPORT_OUTPUT" | grep -Eq '^Import successful\.$' || {
  echo "APEXlang import did not report success." >&2
  exit 1
}

if SOURCE_CHECK=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  < "$SCRIPT_DIR/apex/apex_verify_search_source.sql"); then
  :
else
  printf '%s\n' "$SOURCE_CHECK" >&2
  echo "The installed Search Configuration failed the direct-view source contract." >&2
  exit 1
fi
printf '%s\n' "$SOURCE_CHECK"
printf '%s\n' "$SOURCE_CHECK" | grep -Eq '^SEARCH_SOURCE_CONTRACT_VERIFIED$' || {
  echo "The installed Search Configuration does not satisfy the direct-view source contract." >&2
  exit 1
}

check_vector_index() {
  if INDEX_CHECK=$(compose exec -T oraclefree sqlplus -s / as sysdba < "$SCRIPT_DIR/db/apex_vector_index.sql"); then
    printf '%s\n' "$INDEX_CHECK"
    if printf '%s\n' "$INDEX_CHECK" | grep -Eq '^[[:space:]]*DOC_CHUNKS_HNSW_VERIFIED[[:space:]]*$'; then
      return 0
    fi
  else
    printf '%s\n' "$INDEX_CHECK" >&2
  fi
  echo "App 100 HNSW index did not pass verification ($1)." >&2
  return 1
}

check_vector_index "before sample data"

# Seed only missing, known knowledge examples; never overwrite existing data.
python3 "$SCRIPT_DIR/db/seed/db_seed_business.py"
if [ -n "$LOG_FILE" ]; then
  python3 "$SCRIPT_DIR/db/seed/db_seed_knowledge.py" --log "$LOG_FILE"
else
  python3 "$SCRIPT_DIR/db/seed/db_seed_knowledge.py"
fi

check_vector_index "after sample data"
if [ -n "$LOG_FILE" ]; then
  sh "$SCRIPT_DIR/env/env_log_event.sh" append "$LOG_FILE" \
    "vector-index-verified | before and after sample data | GENDEV.DOC_CHUNKS.CHUNK_EMBEDDING | HNSW | COSINE | accuracy=95" >/dev/null
fi

python3 "$SCRIPT_DIR/db/ords/db_provision_ords_rag.py"

if [ "$INSTALLATION_CHECK" -eq 1 ]; then
  apex_verify_application --installation-check
  echo "App 100 is ready for local use. Full acceptance and official export are separate."
  exit 0
fi
apex_verify_application
if [ "$FILE_MODE" -eq 1 ]; then
  echo "Selected APEXlang files imported into application 100 through database user GENDEV and verified in workspace GENDEV."
else
  echo "APEX application 100 imported through database user GENDEV and verified in workspace GENDEV."
fi
