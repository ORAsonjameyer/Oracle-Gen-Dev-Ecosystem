# APEX GenDev Ecosystem application

The sole local application source is `workdir/projects/apex-gendev-ecosystem/`, exported from the working APEX 26.2 instance after import. It is intentionally Git-ignored and must not be copied into the skill directory. The installer validates and imports this source after Database, ORDS/APEX, and VS Code are ready.

## Target

- Application: **APEX GenDev Ecosystem**
- Application ID: **100**; alias: `APEX-GENDEV-ECOSYSTEM`
- APEX workspace: `GENDEV` (create it if missing; never use `GEN_DEV`)
- Parsing schema: `GENDEV`
- Authentication: Oracle APEX Accounts
- Theme: Universal Theme

The `GENDEV` workspace is mapped to the `GENDEV` database schema. The local `GENDEV_ADMIN` workspace account is created with the workspace on a fresh installation. Its generated password is kept only in the ignored `workdir/projects/howto_work_with_playground.md` copy. Import the app through database user `GENDEV` into this workspace; never import it into `SYS` or `INTERNAL`.

## Pages

| Page | Purpose |
|---|---|
| 1, Home | Describes the local APEX/ORDS/Oracle Database setup, seeded knowledge data, and the VS Code SQL Developer workflow. |
| 2, Knowledge Search | Displays seeded records from `GENDEV.GD_KNOWLEDGE_SEARCH_V` in a report, with document, section, chunk number, and a text preview. |
| 9999, Login | Oracle APEX Accounts sign-in page for the `GENDEV` workspace. |

The database also has a local ONNX embedding model and HNSW index. They are initialized independently by the database scripts; page 2 currently demonstrates the seeded knowledge rows and does not run vector similarity ranking. No external GenAI key is required for this installed application.

## Install and verify

1. Wait for the database, ORDS/APEX, VS Code, and the `GENDEV` schema to be ready.
2. Create the `GENDEV` APEX workspace and schema mapping when they do not exist.
3. Validate `workdir/projects/apex-gendev-ecosystem/` with the installed SQLcl APEXlang compiler.
4. Connect as database user `GENDEV` and import application 100 into workspace `GENDEV` as parsing schema `GENDEV`. If ID 100 already belongs to this canonical app, update it from this source. If a different app uses ID 100, preserve it and stop.
5. Verify the application name, workspace, expected pages, knowledge data source, and local application URL.

Use the [APEXlang export guidance](APEXlang_export.md) before generating a new official export. Keep timestamped SQL output under `workdir/projects/sql_export/`; refresh the APEXlang source in place so only one application copy remains.
