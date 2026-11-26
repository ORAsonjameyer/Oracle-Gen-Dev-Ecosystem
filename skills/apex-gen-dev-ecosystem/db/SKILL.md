---
name: apex-gen-dev-database
description: Maintain the database dependencies of the canonical APEX GenDev application.
---

# APEX GenDev database skill

The local app source at `workdir/projects/apex-gendev-ecosystem/` is canonical.
The tracked `apex_supporting_objects.sql` defines `DOCUMENTATION_TAB`, `DOC_CHUNKS`,
`DOCUMENTATION_CHUNKER`, `KNOWLEDGE_SEARCH`, and their constraints and index.
The model `GENDEV.ALL_MINILM_L12_V2` is a separate dependency. After the application supporting objects exist, use `apex_vector_index.sql` to create or verify the cosine HNSW index on `DOC_CHUNKS.CHUNK_EMBEDDING`; the current APEX search mode remains exact. Preserve existing
document and chunk data. Inspect the target and dependencies before changes.

| Path | Role |
| --- | --- |
| [Compose database initialization](../../../playground_env/db/init/) | Configure the vector pool and load the ONNX model when initializing a fresh database. |
| `099_db_validation.sql` | Verify the installed ONNX model during setup. |
| `seed/` | Provision the business and knowledge examples during app import. Preserve existing user data. |
| `ords/` | Define and provision the authenticated retrieval endpoint after the schema and sample data are available. |
| `reference/` | Inputs from the previous demo. The seed helpers read these files; do not execute the historical SQL unchanged. |

The tracked supporting-object SQL defines the application schema. Use the
application specification's acceptance checks before declaring the setup complete.
