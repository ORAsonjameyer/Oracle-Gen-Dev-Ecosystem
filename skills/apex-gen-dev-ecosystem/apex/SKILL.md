---
name: apex-gen-dev-app
description: Create, validate, import, configure, and export the repository's APEX GenDev application after the Database/ORDS/APEX runtime is healthy.
metadata:
  short-description: Build and operate the APEX GenDev application
---

# APEX GenDev application skill

This is the project-scoped APEX application subskill. Load it after the parent `apex-gen-dev-ecosystem` skill for work inside this directory. It owns the APEX application workflow, while the parent skill owns host setup and overall phase ordering.

This subskill is for the canonical Playground application. Do not use it as a generic replacement for a public APEX application-generation skill when creating unrelated additional applications. Keep those applications in separate source locations.

## Scope and source of truth

- Keep the sole active APEX application source in the Git-ignored `workdir/projects/apex-gendev-ecosystem/` using the standard APEXlang layout: `.apex/`, `application.apx`, `deployments/`, `pages/`, and `shared-components/`. Do not keep an app copy under `skills/` or elsewhere in the repository.
- Treat the local `.apx` files there as the application source of truth. `install_apex_gendev.sql` is an SQLcl installer entry point, not a hand-written replacement for an official APEX export.
- Generate official SQL and APEXlang exports only after a successful live import with `export_apex_gendev_sql.sh`. Keep timestamped SQL exports under `workdir/projects/sql_export/`. Generate APEXlang into a temporary directory, then refresh the one canonical source in `workdir/projects/apex-gendev-ecosystem/`; remove staging data on exit and retain no duplicate app export.
- Keep `deployments/default.json` explicit about the target workspace with `workspace.name: "GENDEV"`; schema `GENDEV` is linked to multiple APEX workspaces, so SQLcl cannot infer the target workspace.
- Keep all application files and instructions in English. Do not add an application README when the root README and this skill already provide the required guidance.

## Required order

1. Confirm Database/ORDS/APEX, VS Code, and the Compose `llama` service are running; require the Granite model API to respond.
2. Ensure workspace `GENDEV` maps to schema `GENDEV`, then create or reuse `Local Granite Playground`. Verify its configuration in `APEX_WORKSPACE_AI_SERVICES` and verify the model endpoint directly. Never open a browser; report APEX Test Connection as unverified unless a documented non-UI API performs it.
3. Inspect the target APEX application ID, workspace, schema, APEX distribution, SQLcl availability, and existing application source before changing anything.
4. If the local source is missing, recreate it from `application-spec.md` using the target APEX 26.2 tooling and save the resulting APEXlang files in `workdir/projects/apex-gendev-ecosystem/`. Preserve every listed Page 2 setting, especially the `P2_SEARCH` request-only state and the complete custom Result Row Template; do not create another copy in the skill directory or treat missing source as permission to skip the app.
5. Validate the APEXlang source only with SQLcl bundled by the SQL Developer VS Code extension inside the playground container. Never resolve SQLcl from the host `PATH` or accept a host `SQLCL_BIN` override. The playground SQLcl 26.3.0 supports MMD `26.2.0+3479`; its known decimal `maxVectorDistance` limitation is why the canonical source uses integer `1`.
6. Before app import, run `db/init/99_validation.sql` and require the expected eight knowledge chunks, non-null embeddings from `GENDEV.ALL_MINILM_L12_V2`, and successful nearest-chunk query results. If these checks fail, fix the database model/seed setup before importing; a successful app import alone does not prove vector search is ready.
7. For the canonical app ID, import only after APEXlang validation and the database vector checks pass. Update an existing copy when its name and alias identify it as this canonical app; preserve every unrelated application and stop if another app occupies the ID.
8. Never open a browser or use App Builder UI for setup. Verify the workspace service through the public `APEX_WORKSPACE_AI_SERVICES` view and inspect App 100 through public APEX views. Use only a documented SQLcl/APEXlang or public PL/SQL API for service assignment. Do not edit APEX internal metadata tables or use the retired configurator. APEX 26.2 currently exposes no documented SQL API for setting the application's default GenAI service; if the supported APEXlang/SQLcl import cannot resolve the workspace service, report the exact pending assignment instead of claiming completion or switching to browser automation. Then verify pages 1, 2, and 9999, workspace/schema mapping, the Knowledge Search report source, and the local application URL.

Do not begin APEX application creation or import until the database, ORDS/APEX, VS Code, and llama model endpoint are ready, the database vector validation passes, and the workspace service catalog matches the configured endpoint and model. This skill covers the final application phase; the parent skill builds and verifies the complete runtime and configures the AI service first.

## Initial decisions and secret handling

For a request that includes environment setup and app import, inspect the app source and runtime configuration during the initial preflight. Do not ask the user to choose a GenAI provider during setup or after import. The local `llama.cpp` server and Granite model are required parts of the normal playground build. Use the `llama` service in `compose.yml`; never install the AI runtime on the host. Configure and test its APEX workspace service before creating or importing the app. Use these defaults and do not ask about values already defined in the repository or implied by the user's request:

- live database import when the user requests importing the app; offline validation only when explicitly requested or when the runtime is unavailable;
- import/update only the canonical app from tracked repository source under the configured application ID without an extra confirmation; preserve all other apps and credentials. If an unrelated app occupies the configured ID, stop and report that conflict rather than deleting it;
- use the Compose-managed `llama.cpp` server with IBM Granite 4.1 3B GGUF as a required part of the normal playground setup; keep the model in the named Compose volume, with no host directory mounts or published port, on a dedicated network accessible to the database but not VS Code. After its model endpoint is ready, create or reuse the APEX workspace service `Local Granite Playground` (`LOCAL_GRANITE`) as Generic (OpenAI API Compatible), Responses API, endpoint `http://llama:8080/v1`, and the exact model ID returned by `GET /v1/models`; no credential is required. Keep `Default for New Apps` off. Never open a browser or automate App Builder UI. Verify workspace-service state via `APEX_WORKSPACE_AI_SERVICES`; for App 100, use only a documented SQLcl/APEXlang or public PL/SQL API to assign the default service. Do not edit APEX internal metadata tables or use the retired configurator. APEX 26.2 currently exposes no documented SQL API for setting the application's default GenAI service; if the supported APEXlang/SQLcl import cannot resolve the workspace service, report the exact pending assignment instead of claiming completion.

For a requested local-model setup, create or reuse the workspace service and assign it to the canonical application's AI Service attribute only through a documented SQLcl/APEXlang or public PL/SQL API. A workspace AI service is visible to all apps in that workspace, while the application attribute selects which service this app uses. If the compiler cannot resolve the existing workspace service and no documented public API is available, leave the app assignment pending and report it; never open a browser or edit APEX internal metadata. For later external provider setup, use the same supported non-UI route where available. APEX manages provider credentials; never request or accept API keys or private keys in chat, shell arguments, environment values, `.apx`, `.sql`, or logs. Never copy secrets into temporary app source. The database ONNX/vector features require no external API key. Do not run the retired `configure_genai_service.sh` workflow.

The local database ONNX embedding model and the Knowledge Search page do not require an external API key.

## Installed application features

- Home page: explains the local database, ORDS/APEX, seeded knowledge data, and VS Code SQL Developer workflow.
- Semantic Search page: uses the `Knowledge-Search` APEX vector Search Configuration over `GENDEV.GD_KNOWLEDGE_SEARCH_V.EMBEDDING` and `LOCAL_ONNX_EMBEDDINGS`. Page 2 keeps the exported `search-results` region settings, the `P2_SEARCH` item in request-only session state, and the complete custom APEX result layout displaying title, chunk text, and vector distance.
- Login page: uses Oracle APEX Accounts in the `GENDEV` workspace.
- The database ONNX model and HNSW index are initialized separately. The vector Search Configuration returns up to 100 nearest chunks; search submits on Enter (`searchAsYouType: false`). SQLcl 26.3.0 rejects `maxVectorDistance: 0.8` as `Invalid integer`, so the temporary import workaround is integer `maxVectorDistance: 1`. This makes the distance cutoff broader and can return weaker matches. Restore `0.8` from the official APEX export once SQLcl accepts decimal values.

When changing a page or component, preserve the one-declaration-per-block APEXlang structure, use compiler-backed property truth where available, and keep database-dependent SQL aligned with the DB subskill's schema contract.

## Conflict and validation rules

- Check every target file and application component before writing. Never silently replace an existing APEX application, application ID, page, GenAI service, or credential.
- If an application ID exists and identifies this canonical app, update it from the validated source. If a different app owns the ID, preserve it and stop. Preserve unrelated workspace apps and credentials.
- Validate with SQLcl `apex validate` before importing. If SQLcl or the APEX runtime is unavailable, report that live validation remains pending; do not claim the app is import-verified.
- Use `git diff --check`, shell syntax checks, and path checks for repository changes. Do not record API keys or connection strings in diagnostics.

## References

- APEXlang structure and authoring: <https://docs.oracle.com/en/database/oracle/apex/26.2/apxdc/working-apexlang.html>
- SQLcl 26.2 APEXlang validate/import/export: <https://docs.oracle.com/en/database/oracle/sql-developer-command-line/>
- APEX GenAI services, AI agents and tools, and natural-language Interactive Reports: [APEX 26.2 App Builder User's Guide](https://docs.oracle.com/en/database/oracle/apex/26.2/htmdb/).
- Agent-aware `APEX_AI.GENERATE`: [APEX 26.2 API Reference](https://docs.oracle.com/en/database/oracle/apex/26.2/aeapi/).
