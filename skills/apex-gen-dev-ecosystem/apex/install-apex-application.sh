#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd -P)
cd "$REPO_ROOT"

SOURCE_DIR=/home/coder/project/apex-gendev-ecosystem
SQLCL_RESOLVER=/usr/local/bin/resolve_sqlcl.sh
APEX_HOST_DIR=$(sh "$SCRIPT_DIR/resolve-apex-host-dir.sh")
export APEX_HOST_DIR

compose() { sh "$REPO_ROOT/skills/apex-gen-dev-ecosystem/run-compose.sh" --apex-dir "$APEX_HOST_DIR" "$@"; }

SQLCL_BIN=$(compose exec -T vscode "$SQLCL_RESOLVER")
compose exec -T vscode test -x "$SQLCL_BIN"

echo "Installation progress [██████████░] 10/11 · Validating and importing APEX application"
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
  -e "select 'KNOWLEDGE_ROWS='||count(*)||'/EMBEDDINGS='||count(embedding) from GENDEV.GD_KNOWLEDGE_SEARCH_V; select case when count(*)=1 then 'ONNX_MODEL_READY' else 'ONNX_MODEL_MISSING' end from all_mining_models where owner='GENDEV' and model_name='ALL_MINILM_L12_V2'; select case when min(distance)<=1 then 'VECTOR_QUERY_READY' else 'VECTOR_QUERY_EMPTY_OR_ABOVE_CUTOFF' end from (select vector_distance(embedding, dbms_vector_chain.utl_to_embedding('How do I retrieve trusted knowledge for an APEX application?', json('{\"provider\":\"database\",\"model\":\"GENDEV.ALL_MINILM_L12_V2\"}')), COSINE) distance from GENDEV.GD_KNOWLEDGE_SEARCH_V order by distance fetch first 5 rows only)")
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
  -e "select application_name from apex_applications where application_id=100")
case "$EXISTING_APP" in
  *"APEX GenDev Ecosystem"*|*"no rows selected"*) ;;
  *)
    echo "Application ID 100 is occupied by a different app; preserved it and stopped." >&2
    exit 1
    ;;
esac

compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "apex import -input $SOURCE_DIR"

APP_CHECK=$(compose exec -T vscode "$SQLCL_BIN" -L -S -name 'GENDEV Playground' \
  -e "select application_name||'|'||workspace from apex_applications where application_id=100; select count(*) from apex_application_pages where application_id=100 and page_id in (1,2,9999)")
printf '%s\n' "$APP_CHECK" | grep -q 'APEX GenDev Ecosystem|GENDEV'
printf '%s\n' "$APP_CHECK" | grep -q '3'
echo "APEX application 100 imported through database user GENDEV and verified in workspace GENDEV."
