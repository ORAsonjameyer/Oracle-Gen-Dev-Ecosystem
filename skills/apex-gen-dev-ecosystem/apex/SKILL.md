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

- Keep the maintainable APEX application source in `APEXlang_export/` using the standard APEXlang layout: `.apex/`, `application.apx`, `deployments/`, `pages/`, and `shared-components/`.
- Treat the tracked `.apx` files as the application source of truth. `install_apex_gendev.sql` is an SQLcl installer entry point, not a hand-written replacement for an official APEX export.
- Generate official SQL and APEXlang exports only after a successful live import with `export_apex_gendev_sql.sh`. Store each run under new timestamped directories in `sql_export/` and `APEXlang_export/`; never overwrite an earlier export.
- Keep all application files and instructions in English. Do not add an application README when the root README and this skill already provide the required guidance.

## Required order

1. Confirm that the core Database/ORDS/APEX Compose runtime is healthy and that the `GENDEV` parsing schema is reachable.
2. Inspect the target APEX application ID, workspace, schema, APEX distribution, SQLcl availability, and existing application source before changing anything.
3. Validate the APEXlang source with `validate_apexlang.sh` when SQLcl is available.
4. For a live run, import only after the validation passes and after an existing application-ID conflict has received an explicit update decision.
5. Configure an external GenAI provider only after the application import succeeds.
6. Verify the application pages, AI service static ID, credential reference, and database grounding page before reporting completion.

Do not start or import the application before the core database and ORDS/APEX runtime. Do not start the optional VS Code service until this application phase has completed or the user explicitly chose to skip it.

## Initial decisions and secret handling

Collect routine decisions in one initial plan whenever this subskill is invoked:

- offline APEXlang validation or live database import;
- APEX workspace, parsing schema, and application ID;
- preserve, update, or replace an existing application ID;
- whether to configure remote generative AI or use only the local ONNX/vector-search demo;
- provider, endpoint, and model when remote GenAI is requested.

Ask for the API key only through a hidden prompt immediately before the approved provider configuration. Never write it to `.apx`, `.sql`, `.env.example`, shell history examples, command output, or logs. Use a disposable local copy for provider metadata and remove it on exit. Store the secret only in the APEX credential store.

The automated provider choices must match the current APEXlang grammar: `openai`, `cohere`, `googleGemini`, `genericOpenaiApiCompatible`, and `ociGenAI`. OCI Generative AI needs OCI-specific tenancy, user, fingerprint, private-key, and region details; do not treat it as an API-key provider or silently create an incomplete service.

The local database ONNX embedding model and the Knowledge Search page do not require an external API key.

## Application features

- Home page: explains the GenDev data and AI path.
- AI Assistant page: calls the APEX 26.1 agent-aware `APEX_AI.GENERATE` overload with agent static ID `GENDEV_AI_AGENT`.
- Knowledge Search page: reads `GENDEV.GD_KNOWLEDGE_SEARCH_V` and demonstrates local database grounding.
- Interactive Report AI: enables APEX 26.1 natural-language search with the `GENDEV_AI_AGENT`.
- Shared AI service: references credential static ID `GENDEV_AI_CREDENTIAL` and is patched only in the disposable provider-specific import copy.

When changing a page or component, preserve the one-declaration-per-block APEXlang structure, use compiler-backed property truth where available, and keep database-dependent SQL aligned with the DB subskill's schema contract.

## Conflict and validation rules

- Check every target file and application component before writing. Never silently replace an existing APEX application, application ID, page, GenAI service, or credential.
- If an application ID exists, display its application name and require an explicit update decision. Preserve existing credentials by default; changing a credential requires a separate explicit confirmation in the same plan.
- Validate with SQLcl `apex validate` before importing. If SQLcl or the APEX runtime is unavailable, report that live validation remains pending; do not claim the app is import-verified.
- Use `git diff --check`, shell syntax checks, and path checks for repository changes. Do not record API keys or connection strings in diagnostics.

## References

- APEXlang structure and authoring: <https://docs.oracle.com/en/database/oracle/apex/26.1/apxdc/working-apexlang.html>
- SQLcl 26.2 APEXlang validate/import/export: <https://docs.oracle.com/en/database/oracle/sql-developer-command-line/>
- APEX GenAI service configuration: <https://docs.oracle.com/en/database/oracle/apex/26.1/apxdc/configuring-generative-ai-service.html>
- APEX AI agents and tools: <https://docs.oracle.com/en/database/oracle/apex/26.1/htmdb/managing-ai-agents-and-ai-tools.html>
- APEX AI natural-language Interactive Reports: <https://docs.oracle.com/en/database/oracle/apex/26.1/htmdb/adding-natural-language-support-to-interactive-reports.html>
- Agent-aware `APEX_AI.GENERATE`: <https://docs.oracle.com/en/database/oracle/apex/26.1/aeapi/APEX_AI.GENERATE-Function-Signature-1.html>
