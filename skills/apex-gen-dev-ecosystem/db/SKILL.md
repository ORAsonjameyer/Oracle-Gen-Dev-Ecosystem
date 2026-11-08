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

The application specification requires the previous business and knowledge
sample data to be available after a fresh installation and to be preserved on
reuse. The current first-init scripts load the ONNX model but do not yet seed
those examples. Reconcile their implementation and the ORDS retrieval endpoint
with the new application schema before declaring the installer complete. The
tracked supporting-object SQL and the application Supporting Objects install
script define the application schema. Completion remains dependent on migrating
and validating the acceptance checks. SQL syntax checks alone do not establish
behavior.
