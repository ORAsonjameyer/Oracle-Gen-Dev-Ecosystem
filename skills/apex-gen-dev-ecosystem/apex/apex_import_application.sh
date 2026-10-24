#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd -P)
cd "$REPO_ROOT"
LOG_FILE=
if [ "${1:-}" = --log ] && [ "$#" -eq 2 ]; then
  LOG_FILE=$2
elif [ "$#" -ne 0 ]; then
  echo "Usage: $0 [--log <install-log>]" >&2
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

compose() { sh "$REPO_ROOT/skills/apex-gen-dev-ecosystem/env/env_run_compose.sh" --apex-dir "$APEX_HOST_DIR" "$@"; }

SQLCL_BIN=$(compose exec -T vscode "$SQLCL_RESOLVER")
compose exec -T vscode test -x "$SQLCL_BIN"

echo "Validating and importing the canonical APEX application"
TARGET_CHECK=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "select case when user='GENDEV' and exists (select 1 from apex_workspace_schemas where workspace_name='GENDEV' and schema='GENDEV') then 'GENDEV_TARGET_READY' else 'WRONG_APEX_TARGET' end from dual")
case "$TARGET_CHECK" in
  *GENDEV_TARGET_READY*) ;;
  *)
    echo "Refusing the APEX import: the GENDEV database account or its GENDEV workspace mapping is not active." >&2
    exit 1
    ;;
esac

VECTOR_CHECK=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "select 'KNOWLEDGE_ROWS='||count(*)||'/EMBEDDINGS='||count(case when embedding is not null then 1 end) from GENDEV.GD_KNOWLEDGE_SEARCH_V; select case when count(*)=1 then 'ONNX_MODEL_READY' else 'ONNX_MODEL_MISSING' end from all_mining_models where owner='GENDEV' and model_name='ALL_MINILM_L12_V2'; select case when min(distance)<=1 then 'VECTOR_QUERY_READY' else 'VECTOR_QUERY_EMPTY_OR_ABOVE_CUTOFF' end from (select vector_distance(embedding, dbms_vector_chain.utl_to_embedding('How do I retrieve trusted knowledge for an APEX application?', json('{\"provider\":\"database\",\"model\":\"GENDEV.ALL_MINILM_L12_V2\"}')), COSINE) distance from GENDEV.GD_KNOWLEDGE_SEARCH_V order by distance fetch first 5 rows only)")
printf '%s\n' "$VECTOR_CHECK"
printf '%s\n' "$VECTOR_CHECK" | grep -q 'KNOWLEDGE_ROWS=8/EMBEDDINGS=8' || {
  echo "Refusing the APEX import: expected eight seeded knowledge chunks with embeddings in GD_KNOWLEDGE_SEARCH_V." >&2
  exit 1
}
printf '%s\n' "$VECTOR_CHECK" | grep -q 'ONNX_MODEL_READY' || {
  echo "Refusing the APEX import: GENDEV.ALL_MINILM_L12_V2 is not installed." >&2
  exit 1
}
printf '%s\n' "$VECTOR_CHECK" | grep -q 'VECTOR_QUERY_READY' || {
  echo "Refusing the APEX import: the known vector query returned no match inside maxVectorDistance 1." >&2
  exit 1
}

VALIDATION_OUTPUT=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "apex validate -input $SOURCE_DIR")
printf '%s\n' "$VALIDATION_OUTPUT"
printf '%s\n' "$VALIDATION_OUTPUT" | grep -Eq '^Validation successful\.$' || {
  echo "APEXlang validation did not report success; refusing to import." >&2
  exit 1
}

EXISTING_APP=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "select case when count(*)=0 then 'APP_ID_AVAILABLE' when count(case when application_name='APEX GenDev Ecosystem' and alias='APEX-GENDEV-ECOSYSTEM' and workspace='GENDEV' and owner='GENDEV' then 1 end)=1 then 'CANONICAL_APP_TARGET' else 'APP_ID_CONFLICT' end from apex_applications where application_id=100")
case "$EXISTING_APP" in
  *APP_ID_AVAILABLE*|*CANONICAL_APP_TARGET*) ;;
  *)
    echo "Application ID 100 is occupied by a different app; preserved it and stopped." >&2
    exit 1
    ;;
esac

IMPORT_OUTPUT=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "apex import -input $SOURCE_DIR")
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

apex_verify_application
echo "APEX application 100 imported through database user GENDEV and verified in workspace GENDEV."
