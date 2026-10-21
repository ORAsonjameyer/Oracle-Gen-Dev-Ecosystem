# APEX GenDev Ecosystem application

The sole local application source is `workdir/projects/apex-gendev-ecosystem/`, exported from the working APEX 26.2 instance after import. It is intentionally Git-ignored and must not be copied into the skill directory. The installer validates and imports this source after Database, ORDS/APEX, and VS Code are ready.

## Target

- Application: **APEX GenDev Ecosystem**
- Application ID: **100**; alias: `APEX-GENDEV-ECOSYSTEM`
- APEX workspace: `GENDEV` (create it if missing)
- Parsing schema: `GENDEV`
- Authentication: Oracle APEX Accounts
- Theme: Universal Theme

The `GENDEV` workspace is mapped to the `GENDEV` database schema. The workspace login is also `GENDEV`, with the fixed non-production playground password documented in the how-to. The APEX workspace account and database user are separate accounts with the same username. Import the app through database user `GENDEV` into this workspace.

## Pages

| Page | Purpose |
|---|---|
| 1, Home | Describes the local APEX/ORDS/Oracle Database setup, seeded knowledge data, and the VS Code SQL Developer workflow. |
| 2, Semantic Search | Searches the seeded knowledge chunks by vector similarity and displays each result's document title and chunk text. The page uses an APEX Search region backed by the `Knowledge-Search` vector search configuration. |
| 9999, Login | Oracle APEX Accounts sign-in page for the `GENDEV` workspace. |

The `Knowledge-Search` configuration searches `GENDEV.GD_KNOWLEDGE_SEARCH_V.EMBEDDING` with the `LOCAL_ONNX_EMBEDDINGS` provider (`GENDEV.ALL_MINILM_L12_V2`). It maps `CHUNK_ID` as the key, `DOCUMENT_TITLE` as the title, and `CHUNK_TEXT` as the description, with `maxRowsToReturn` set to 100 and `maxVectorDistance` set to `0.8`. The distance cutoff filters out candidates beyond that configured distance. Search runs when the user submits the term (Enter), not while typing. No external GenAI key is required for database embeddings.

The live APEXlang export records `maxVectorDistance: 0.8`. SQLcl 26.3.0 currently rejects that generated decimal during `apex validate` with `Invalid integer`, even though APEX exports and runs the setting. Preserve the exported value; do not change it to an integer just to satisfy this compiler check.

## Install and verify

1. Wait for the database, ORDS/APEX, VS Code, and the `GENDEV` schema to be ready.
2. Create the `GENDEV` APEX workspace and schema mapping when they do not exist.
3. Validate `workdir/projects/apex-gendev-ecosystem/` with the installed SQLcl APEXlang compiler.
4. Connect as database user `GENDEV` and import application 100 into workspace `GENDEV` as parsing schema `GENDEV`. If ID 100 already belongs to this canonical app, update it from this source. If a different app uses ID 100, preserve it and stop.
5. Verify the application name, workspace, expected pages, vector search configuration and provider, seeded data, and local application URL.

Use the [APEXlang export guidance](APEXlang_export.md) before generating a new official export. Keep timestamped SQL output under `workdir/projects/sql_export/`; refresh the APEXlang source in place so only one application copy remains.
