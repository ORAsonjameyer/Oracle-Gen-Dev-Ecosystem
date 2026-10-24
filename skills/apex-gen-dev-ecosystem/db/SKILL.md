---
name: apex-gen-dev-database
description: Create, evolve, validate, and safely operate the repository's Oracle AI Database 26ai Free demo schema, ONNX embeddings, vector search, and ORDS grounding API.
metadata:
  short-description: Build and operate the APEX GenDev database
---

# APEX GenDev database skill

This is the project-scoped database subskill. Load it after the parent `apex-gen-dev-ecosystem` skill for work inside this directory. It owns the repository's schema and data workflow; the parent skill owns host setup, Compose startup, and the overall Database/ORDS/APEX-to-VS Code order.

This subskill protects and evolves the canonical Playground database. For unrelated application databases, advanced migrations, or broad Oracle administration, use the public Database skill when available and keep those changes outside this demo schema unless the user explicitly expands its scope.

## Scope and public database skill usage

- Keep database source under `db/init/`, `db/ords/`, and the local model downloader in this directory.
- Use the public Oracle Database skill when it is available as a secondary technical reference. Its useful routes include schema discovery, idempotency, destructive-operation guards, schema migrations, SQLcl, `DBMS_VECTOR`, vector search, and ORDS. Do not copy its large documentation tree into this repository.
- The public skill never overrides this project's paths, Compose lifecycle, first-initialization rules, secret policy, or explicit overwrite confirmations.
- Keep all project database instructions and committed SQL in English.

## Required order

1. Inspect the host platform, Compose file, `../skills/apex-gen-dev-ecosystem/env/env.playground`, running containers, database volume, target schema, and all existing DB scripts.
2. Resolve whether this is a fresh database volume or an existing stateful database. `db/init/` scripts run automatically only on first initialization.
3. Check that the configured ONNX destination is this repository's ignored `workdir/downloads/onnx/`, then download the public `all-MiniLM-L12-v2` model there. The guided install already authorizes this ordinary package download; do not ask for separate download or destination approval.
4. Start and verify Oracle AI Database 26ai Free before applying ORDS metadata.
5. Apply `db/ords/010_db_ords_rag_api.sql` only after ORDS is healthy.
6. Run validation queries and verify the schema, sample data, model, embeddings, vector index, and optional ORDS retrieval endpoint.
7. Hand off to the APEX application subskill only after the database contract is verified.

## Initialization contract

The initialization sequence is:

- `010_db_schema.sql`: GenDev tables, constraints, views, and supporting objects;
- `020_db_onnx_model.sql`: loads the database-resident ONNX model from `/opt/oracle/onnx`;
- `030_db_sample_data.sql`: loads deterministic sample customers, products, orders, knowledge sources, documents, and chunks;
- `040_db_vector_search.sql`: creates the vector search index only when `VECTOR_MEMORY_SIZE` is active; it is also mounted as a startup script so the index can be created after the CDB SPFILE setting takes effect;
- `099_db_validation.sql`: reports the expected object, model, row-count, embedding, and index state.

The first-init script `000_db_vector_pool.sql` persists `VECTOR_MEMORY_SIZE=128M` in the CDB SPFILE before the sample index step. The install request authorizes restarting only this project's `oraclefree` service to activate that setting. After first initialization, restart it automatically without asking, preserve the volume, wait for the database healthcheck, and verify the active CDB/PDB value and the HNSW index. The idempotent startup script creates the index. Never delete the database volume to apply this parameter.

Do not treat `db/init/` as a migration mechanism. For an existing volume, do not assume the scripts will replay. Offer a separate, reviewed SQLcl execution path or a deliberately confirmed reset; never use `podman-compose down -v` without explicit approval.

## Safety and idempotency

- Inspect before writing or executing. Never silently overwrite SQL scripts, model files, logs, exports, containers, volumes, or ORDS metadata.
- Prefer idempotent DDL and seed logic. When a statement cannot be safely rerun, guard it with existence checks or stop with a precise conflict instead of swallowing errors.
- Target Oracle AI Database 26ai exclusively and use native `CREATE ... IF NOT EXISTS` or `DROP ... IF EXISTS` syntax where the object type supports it. Preserve explicit validation for objects whose definition must also be checked, such as the ONNX directory path and the vector index configuration.
- Use least-privilege connections for application work. Use the administrative connection only for operations that require it, and never place passwords in tracked files or logs.
- Keep the database password, connection strings, registry credentials, and API keys outside the repository. The ONNX embedding path does not require an external AI provider or API key.
- Validate both success and failure states. Record redacted results in a unique local log; never log full `.env` contents or secrets.

## Feature contract

The schema supports the GenDev data and AI grounding stream:

`relational sample data → knowledge chunks → database ONNX embeddings → vector search → optional ORDS retrieval → APEX Knowledge Search`

The APEX app may depend on `GENDEV.GD_KNOWLEDGE_SEARCH_V`, the embedding column, and the database model `GENDEV.ALL_MINILM_L12_V2`. If those names or dimensions change, update the database and APEX subskills together and validate the app query before import.

External provider keys belong to the APEX application/provider workflow, not to database initialization. Do not request an API key for the local embedding model or the ORDS retrieval API.

## Completion criteria

Report the selected database image and volume state, model download status, initialization result, validation result, ORDS result, and any skipped or blocked step. Completion requires runtime evidence; a valid SQL file alone is not proof that the database is ready.

## References

- Oracle ONNX model import guidance: <https://docs.oracle.com/en/database/oracle/oracle-database/26/vecse/import-pretrained-models-onnx-format-vector-generation-database.html>
- Oracle Database vector search: <https://docs.oracle.com/en/database/oracle/oracle-database/26/vecse/>
- Oracle ORDS documentation: <https://docs.oracle.com/en/database/oracle/oracle-rest-data-services/>
