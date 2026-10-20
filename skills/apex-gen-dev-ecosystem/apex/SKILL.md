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
- Keep all application files and instructions in English. Do not add an application README when the root README and this skill already provide the required guidance.

## Required order

1. Confirm that the complete Database/ORDS/APEX/VS Code environment is running and that the `GENDEV` parsing schema is reachable.
2. Inspect the target APEX application ID, workspace, schema, APEX distribution, SQLcl availability, and existing application source before changing anything.
3. If the local source is missing, recreate it from `application-spec.md` using the target APEX 26.2 tooling and save the resulting APEXlang files in `workdir/projects/apex-gendev-ecosystem/`; do not create another copy in the skill directory or treat missing source as permission to skip the app.
4. Validate the APEXlang source with `validate_apexlang.sh` when SQLcl is available.
5. For the canonical app ID, import only after validation passes. Update an existing copy when its name and alias identify it as this canonical app; preserve every unrelated application and stop if another app occupies the ID.
6. After import, verify the app and its local pages, then ask the user to choose exactly one: `1) OCI Generative AI`, `2) OpenAI`, `3) Anthropic Claude`, or `4) No external provider`. Do not ask this during preflight. APEX Generative AI Services are workspace-level objects and are not created by importing the app.
7. For choices 1–3, configure the selected service in APEX Builder > Workspace Utilities > Generative AI, enter the secret directly into APEX's credential form, run **Test Connection**, and save only after it succeeds. For choice 4, record that no external provider was requested. The successful-implementation message is allowed only after the selected service passes its connection test or choice 4 is explicitly selected.
8. Verify pages 1, 2, and 9999, workspace/schema mapping, the Knowledge Search report source, the local application URL, and the selected provider outcome before reporting completion.

Do not begin application creation or import until the core database, ORDS/APEX, and VS Code environment is running and verified. This skill covers the later application phase; the parent skill starts VS Code as part of environment setup.

## Initial decisions and secret handling

For a request that includes environment setup and app import, inspect the app source and runtime configuration during the initial preflight, Do not ask for the GenAI provider until after app import and verification. If this subskill is invoked on its own, use the same post-import provider step. Use these defaults and do not ask about values already defined in the repository or implied by the user's request:

- live database import when the user requests importing the app; offline validation only when explicitly requested or when the runtime is unavailable;
- import/update only the canonical app from tracked repository source under the configured application ID without an extra confirmation; preserve all other apps and credentials. If an unrelated app occupies the configured ID, stop and report that conflict rather than deleting it;
- use default service name, static ID, endpoint, and model values unless a provider requires a user-specific value.

After the app is imported and verified, ask the provider choice with these exact options: `1) OCI Generative AI`, `2) OpenAI`, `3) Anthropic Claude`, `4) No external provider`. Ask only the follow-up details required by that choice. Never request or accept API keys or private keys in chat, shell arguments, environment values, `.apx`, `.sql`, or logs. Have the user enter secrets directly in the APEX credential fields; APEX stores them as Web Credentials. Do not copy secrets into a temporary app source or run the retired `configure_genai_service.sh` workflow.

Provider-specific follow-up information:

- **OpenAI:** Ask only that the user has an OpenAI API key. Use the standard OpenAI base URL, the current default Responses API, and default service name/static ID/model unless APEX requires the user to select a model. The API key is entered directly in APEX.
- **Anthropic Claude:** Ask only that the user has an Anthropic API key. Use APEX's Anthropic provider defaults and default service name/static ID/model unless APEX requires a model selection. Enter the API key directly in APEX.
- **OCI Generative AI:** Ask for the OCI region, compartment OCID, and serving mode (On-Demand or Dedicated). For Dedicated, also ask for the endpoint ID. If the Responses API is selected, ask for the OCI Project ID; otherwise use the default Generic API. For OCI API-key authentication, the credential requires the OCI user OCID, tenancy OCID, public-key fingerprint, and private key in PEM format; enter the private key directly in APEX, never chat. Keep the service's region and credential region aligned.

Use APEX's **Test Connection** before saving. If authentication, network access, or provider-side permissions fail, report the exact non-secret error and do not emit the successful-implementation message. The local database ONNX embedding model and Knowledge Search page do not require an external API key.

The local database ONNX embedding model and the Knowledge Search page do not require an external API key.

## Installed application features

- Home page: explains the local database, ORDS/APEX, seeded knowledge data, and VS Code SQL Developer workflow.
- Knowledge Search page: reports seeded rows from `GENDEV.GD_KNOWLEDGE_SEARCH_V` with document, section, chunk, and preview columns.
- Login page: uses Oracle APEX Accounts in the `GENDEV` workspace.
- The database's ONNX model and HNSW index are initialized separately; page 2 is a knowledge-data report and does not currently perform vector ranking.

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
