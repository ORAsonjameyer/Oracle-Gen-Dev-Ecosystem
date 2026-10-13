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

1. Confirm that the complete Database/ORDS/APEX/VS Code environment is running and that the `GENDEV` parsing schema is reachable.
2. Inspect the target APEX application ID, workspace, schema, APEX distribution, SQLcl availability, and existing application source before changing anything.
3. Validate the APEXlang source with `validate_apexlang.sh` when SQLcl is available.
4. For a live run, import only after the validation passes and after an existing application-ID conflict has received an explicit update decision.
5. Configure an external GenAI provider only after the application import succeeds.
6. Verify the application pages, AI service static ID, credential reference, and database grounding page before reporting completion.

Do not begin application creation or import until the core database, ORDS/APEX, and VS Code environment is running and verified. This skill covers the later application phase; the parent skill starts VS Code as part of environment setup.

## Initial decisions and secret handling

For a request that includes environment setup and app import, inspect the app source and runtime configuration during the initial preflight, then collect any genuinely missing decisions in one grouped plan before downloads or service startup. If this subskill is invoked on its own, collect required decisions at its start. Use these defaults and do not ask about values already defined in the repository or implied by the user's request:

- live database import when the user requests importing the app; offline validation only when explicitly requested or when the runtime is unavailable;
- the configured APEX workspace, parsing schema, and application ID;
- import/update only the canonical app from tracked repository source under the configured application ID without an extra confirmation; preserve all other apps and credentials. If an unrelated app occupies the configured ID, stop and report that conflict rather than deleting it;
- local ONNX/vector-search demo without remote generative AI unless the user requests a provider;
- provider, endpoint, model, and secret only when remote GenAI is requested.

Ask for the API key only through a hidden prompt immediately before the approved provider configuration. Never write it to `.apx`, `.sql`, shell history examples, command output, or logs. Use a disposable local copy for provider metadata and remove it on exit. Store the secret only in the APEX credential store.

The automated provider choices must match the current APEXlang grammar: `openai`, `cohere`, `googleGemini`, `genericOpenaiApiCompatible`, and `ociGenAI`. OCI Generative AI needs OCI-specific tenancy, user, fingerprint, private-key, and region details; do not treat it as an API-key provider or silently create an incomplete service.

The local database ONNX embedding model and the Knowledge Search page do not require an external API key.

## Application features

- Home page: explains the GenDev data and AI path.
- AI Assistant page: calls the APEX 26.2 agent-aware `APEX_AI.GENERATE` overload with agent static ID `GENDEV_AI_AGENT`.
- Knowledge Search page: reads `GENDEV.GD_KNOWLEDGE_SEARCH_V` and demonstrates local database grounding.
- Interactive Report AI: enables APEX 26.2 natural-language search with the `GENDEV_AI_AGENT`.
- Shared AI service: references credential static ID `GENDEV_AI_CREDENTIAL` and is patched only in the disposable provider-specific import copy.

When changing a page or component, preserve the one-declaration-per-block APEXlang structure, use compiler-backed property truth where available, and keep database-dependent SQL aligned with the DB subskill's schema contract.

## Conflict and validation rules

- Check every target file and application component before writing. Never silently replace an existing APEX application, application ID, page, GenAI service, or credential.
- If an application ID exists, display its application name and require an explicit update decision. Preserve existing credentials by default; changing a credential requires a separate explicit confirmation in the same plan.
- Validate with SQLcl `apex validate` before importing. If SQLcl or the APEX runtime is unavailable, report that live validation remains pending; do not claim the app is import-verified.
- Use `git diff --check`, shell syntax checks, and path checks for repository changes. Do not record API keys or connection strings in diagnostics.

## References

- APEXlang structure and authoring: <https://docs.oracle.com/en/database/oracle/apex/26.2/apxdc/working-apexlang.html>
- SQLcl 26.2 APEXlang validate/import/export: <https://docs.oracle.com/en/database/oracle/sql-developer-command-line/>
- APEX GenAI services, AI agents and tools, and natural-language Interactive Reports: [APEX 26.2 App Builder User's Guide](https://docs.oracle.com/en/database/oracle/apex/26.2/htmdb/).
- Agent-aware `APEX_AI.GENERATE`: [APEX 26.2 API Reference](https://docs.oracle.com/en/database/oracle/apex/26.2/aeapi/).
