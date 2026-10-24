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
- Treat `apex_application_spec.md` as the required application contract and the local `.apx` files as its implementation. Read both before every generation, reuse, or import. Existing source and previous exports do not override the specification. The shell importer is the sole import entry point and owns the required source, metadata and native HTTP gates.
- Generate official SQL and APEXlang exports only after a successful live import with `apex_export_application.sh`. Keep timestamped SQL exports under `workdir/projects/sql_export/`. Generate APEXlang into a temporary directory, then refresh the one canonical source in `workdir/projects/apex-gendev-ecosystem/`; remove staging data on exit and retain no duplicate app export.
- Keep `deployments/default.json` explicit about the target workspace with `workspace.name: "GENDEV"`; schema `GENDEV` is linked to multiple APEX workspaces, so SQLcl cannot infer the target workspace.
- Keep all application files and instructions in English. Do not add an application README when the root README and this skill already provide the required guidance.

## Required order

1. Confirm Database/ORDS/APEX, VS Code, and the Compose `llama` service are running; require the Granite model API to respond.
2. Ensure workspace `GENDEV` maps to schema `GENDEV`. Run `python3 apex/apex_prepare_local_ai_service.py` from the parent skill directory after VS Code is ready. It verifies the model endpoint and any existing `Local Granite Playground` service. If the service is missing, record it as pending and include its `genAIService LOCAL_GRANITE` workspace component with the canonical app. SQLcl does not support this workspace-only import: import the service and app together, then require service catalog, app assignment and functional AI checks. Never claim readiness for a merely pending service. Never open a browser; report APEX Test Connection as unverified unless a documented non-UI API performs it.
3. Inspect the target APEX application ID, workspace, schema, APEX distribution, SQLcl availability, and existing application source before changing anything.
4. Run `python3 apex/apex_generate_application.py` from the parent skill directory. If the local source is missing, it uses the bundled SQLcl to generate a fresh official starter, authors the specified components with the complete Result Row Template read from `apex_application_spec.md`, checks the source contract, validates it, and populates the sole canonical directory. Existing source is retained for conformance checks. `--validate-only` exercises fresh generation without changing the installed app or canonical source. Preserve every listed Page 2 setting, especially the `P2_SEARCH` request-only state and the complete custom Result Row Template; do not create another copy in the skill directory or treat missing source as permission to skip the app.
5. Compare the source to every requirement in `apex_application_spec.md`, including the direct Table/View source and all Page 2 settings. Then validate the APEXlang source only with SQLcl bundled by the SQL Developer VS Code extension inside the playground container. Never resolve SQLcl from the host `PATH` or accept a host `SQLCL_BIN` override. Compiler success proves syntax, not conformance. The playground SQLcl 26.3.0 supports MMD `26.2.0+3479`; its known decimal `maxVectorDistance` limitation is why the canonical source uses integer `1`.
6. Before app import, run `db/init/099_db_validation.sql` and require the expected eight knowledge chunks, non-null embeddings from `GENDEV.ALL_MINILM_L12_V2`, and successful nearest-chunk query results. If these checks fail, fix the database model/seed setup before importing; a successful app import alone does not prove vector search is ready.
7. For the canonical app ID, import only after APEXlang validation and the database vector checks pass. Update an existing copy when its name and alias identify it as this canonical app; preserve every unrelated application and stop if another app occupies the ID.
8. Never open a browser or use App Builder UI for setup. Verify the workspace service through the public `APEX_WORKSPACE_AI_SERVICES` view and inspect App 100 through public APEX views. Use only a documented SQLcl/APEXlang or public PL/SQL API for service assignment. Do not edit APEX internal metadata tables or use the retired configurator. APEX 26.2 currently exposes no documented SQL API for setting the application's default GenAI service; if the supported APEXlang/SQLcl import cannot resolve the workspace service, report the exact pending assignment instead of claiming completion or switching to browser automation. Then verify pages 0, 1, 2, and 9999, workspace/schema mapping, the Knowledge Search report source, and the local application URL.

Do not begin APEX application creation or import until the database, ORDS/APEX, VS Code, and llama model endpoint are ready and the database vector validation passes. Verify an existing workspace service before import; a missing service is provisioned through the supported joint service/app import described above. Require the matching service catalog and app assignment after import. This skill covers the final application phase; the parent skill builds and verifies the complete runtime and configures the AI service first.

## Required conformance gates

Before import, confirm that `Knowledge-Search` uses `source.type: tableView` (APEX `TABLE`, also the implicit default in official exports), `tableOwner: GENDEV`, and `tableName: GD_KNOWLEDGE_SEARCH_V`. A `sqlQuery` selecting from the view is a different source type and must be corrected in the implementation before import. Do not change the specification to make an existing implementation pass.

Use [apex_import_application.sh](apex_import_application.sh) for every canonical app import, including an agent-driven rebuild. Correct defects in this repository script and rerun it; do not substitute an ad hoc importer or bypass a failed gate. Before import, the script runs `apex_verify_application.py --source-only` to compare the complete component contract, including theme, navigation, field styling and row HTML. After import, it executes [apex_verify_search_source.sql](apex_verify_search_source.sql) through the playground's bundled SQLcl, connected as `GENDEV`. Require both a successful command exit and the exact output marker `SEARCH_SOURCE_CONTRACT_VERIFIED`. A missing marker, SQL error, or substitution prompt is a failed check. Keep SQLcl substitution disabled when verifying HTML templates containing `&...` placeholders.

Compare the remaining installed settings to `apex_application_spec.md` using public APEX views and the checked official APEXlang export: app/workspace/schema and AI assignment, pages 0/1/2/9999, search mappings/provider/metric/cutoff/row limit, Page 2 region template and Static ID, search field region/slot/placeholder/request-only state, Enter-triggered search, pagination/lazy loading/result count, and the complete Result Row Template. Record expected value, observed value, and pass/fail for each requirement in the local run log. Test semantic search separately, then require the authenticated native Page 2 HTTP/AJAX acceptance test specified in `apex_application_spec.md`: `dev` must return one configuration and eight nonempty rendered result rows. Database/API rows alone cannot replace this check. Do not infer visual presentation correctness from HTTP responses.

The importer then runs `apex_verify_application.py` for public metadata, default AI and authenticated native HTTP checks; this is the tracked acceptance test, not a diagnostic copy under `workdir/logs`. Export and promote canonical source only after these gates pass. The exporter checks the staged official APEXlang export against the same complete source contract before promotion, preserving local deployment settings and the bind-mounted directory inode. Retain the source-to-spec comparison in the local log before promotion; an export of an incorrect installed app is not evidence of correctness. State which verification was performed and whether visual browser verification was omitted. If any required setting cannot be verified, report setup as incomplete with that setting identified.

## Initial decisions and secret handling

For a request that includes environment setup and app import, inspect the app source and runtime configuration during the initial preflight. Do not ask the user to choose a GenAI provider during setup or after import. The local `llama.cpp` server and Granite model are required parts of the normal playground build. Use the `llama` service in `compose.yml`; never install the AI runtime on the host. Verify an existing workspace service first; provision a missing service with the app through the supported joint import, then verify the service and app assignment. Use these defaults and do not ask about values already defined in the repository or implied by the user's request:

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
