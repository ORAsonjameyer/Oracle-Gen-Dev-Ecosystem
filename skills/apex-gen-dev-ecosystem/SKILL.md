---
name: apex-gen-dev-ecosystem
description: Guide a new user through installing and operating the Oracle APEX Gen Dev Ecosystem, and build, document, validate, and evolve its containerized Podman/Oracle AI Database 26ai Free/ORDS/APEX 26.2 workflow.
metadata:
  short-description: Operate the APEX Gen Dev Ecosystem
---

# APEX GEN DEV ECOSYSTEM

Use this skill when a task concerns this repository's local APEX playground, its executable Podman Compose workflow, its article-derived documentation, or its reusable setup guidance.

## Guided first-run onboarding

When a new user says `Please install APEX Gen Dev`, treat it as a complete guided installation request. The user should not need to know the commands or repository structure. If not indicated differently work with sane defaults and prompt the user as little as possible, assume a _silent_ mode installation. This is a dedicated playground environment and can be brought up and torn down at any time. No special precautions are to be taken.

- Start by detecting the host platform (macOS, Linux, Windows, or Windows + WSL2), current working directory, installed Podman tooling, existing Compose files, containers, volumes, `../skills/apex-gen-dev-ecosystem/env/env.playground`, APEX directory, and the repository state. If the platform is not known, ask the user before selecting commands or paths.
- If a local `.env` file exists ignore it and make sure all environment variables in `skills/apex-gen-dev-ecosystem/env/env.playground` are present. The source of truth is `skills/apex-gen-dev-ecosystem/env/env.playground`
- If no local `.env` file exists, don't create one and stick to `skills/apex-gen-dev-ecosystem/env/env.playground`
- Complete the read-only preflight before asking anything: collect all routine choices in one initial questionnaire, including platform, proposed destinations, permission to install missing prerequisites, registry/download readiness, local credential setup, and how to handle any existing components.
- In the absence of podman and podman compose, check if you can find docker and docker compose. Use whichever you find present.
- Explain the planned stages in plain English: platform-specific prerequisites, destination directories, configuration, image/package downloads including the public ONNX model, core Database/ORDS/APEX Compose startup, database model/seed validation, optional ORDS retrieval metadata, core health checks, and only then optional VS Code Compose startup. Do not use the `-slim` image, it does not contain Oracle TEXT, required for `DBMS_VECTOR_CHAIN`
- After inspection, present one concise installation plan containing the detected platform, target directories, configuration changes, prerequisite installations, downloads, and the two startup phases. Ask once for confirmation of all listed non-destructive actions instead of asking before each individual download or installer step.
- Read the documentation covering vector indices and the vector pool at https://docs.oracle.com/en/database/oracle/oracle-database/26/vecse/size-vector-pool.html and size the vector pool as applicable. Begin with a vector_area_size of 128M unless the documentation suggests otherwise.
- Group ordinary conflict decisions into the same summary when possible. Ask a follow-up only when an existing file, container, machine, network, or volume needs a different decision, or when a destructive action, Oracle login/terms prompt, missing credential, or unexpected blocker requires separate consent.
- Use a single checkpoint in this form: `Detected platform: <platform>. Proposed paths: <paths>. Planned actions: <prerequisites, downloads, core startup, verification, APEX app import/provider setup, VS Code startup>. Conflicts: <none or list>. Continue with this plan?`
- After the initial confirmation, run the approved plan without routine questions. Verify each state-changing step, continue automatically to the next stage when checks pass, and stop only for a listed exception or a genuine blocker.
- At the start of the approved run, create one unique log file under `logs/` (for example `logs/install-YYYYMMDD-HHMMSS.log`). Record timestamps, stages, commands, exit status, download results, health checks, and endpoint checks. Never overwrite an existing log and never record passwords, tokens, connection strings contents.
- Continue until the playground is either verified and reachable or a precise external prerequisite blocks progress. Never claim completion from configuration validation alone.
- Enforce the two-phase startup order: first start and verify Oracle AI Database 26ai Free, ORDS, and the complete APEX 26.2 distribution; start the optional `vscode` service only after the core runtime is healthy and reachable. Do not use an all-services `podman-compose up -d` as the first startup command because it also starts VS Code.
- Run the APEXlang application stage after the core runtime health checks and before the optional VS Code stage. Ask for the external provider and masked API key using `skills/apex-gen-dev-ecosystem/apex/configure_genai_service.sh`
- When the approved plan includes the grounding demo, download the public Oracle-augmented `all-MiniLM-L12-v2` ONNX model into the ignored `workdir/onnx/` directory before starting `oraclefree`. Let the Oracle container initialize `db/init/` on a fresh database volume, then apply `db/ords/01_ords_rag_api.sql` only after ORDS is healthy. This is an approved installation stage, not a new routine question. Do not request an API key for the in-database ONNX embeddings or the retrieval endpoint.

## Repository contract

- Treat `README.md`, `docs/`, `compose.yml`, `skills/apex-gen-dev-ecosystem/env/env.playground`, and `images/` as the user-facing setup surface.
- Keep the documentation modular: the Developer Playground article belongs in `docs/apex-developer-playground.md`; future database and APEX application articles should get their own Markdown files.
- Keep the small demonstration database under `skills/apex-gen-dev-ecosystem/db/`: files in `db/init/` are mounted into the Oracle AI Database 26ai Free initialization directory and run only when a new database volume is initialized; files in `db/ords/` are applied after ORDS is healthy because they create ORDS metadata.
- Keep the APEX application under `skills/apex-gen-dev-ecosystem/apex/` as a compact, version-controlled APEXlang project. Keep `APEXlang_export/application.apx`, `APEXlang_export/pages/`, `APEXlang_export/shared-components/`, `APEXlang_export/.apex/apexlang.json`, and `APEXlang_export/deployments/` together; keep SQLcl wrappers and SQL exports separate from that source tree.
- For APEX application work, read `apex/SKILL.md` before editing app artifacts. For database schema or feature work, read `db/SKILL.md` before editing SQL. These are project-scoped subskills that keep the main skill compact and make the workflows reproducible.
- For official APEXlang exports or work involving generated export directories, read [APEXlang export guidance](apex/APEXlang_export.md). Keep tracked application source separate from timestamped export artifacts; generated exports must not replace the maintained source files.
- Treat the APEX application as a later installation stage: import it only after the Database/ORDS/APEX runtime is healthy and the parsing schema is reachable. The database's local ONNX embedding model does not require an external API key.
- When the APEX app needs a remote generative AI provider, ask for the provider and API key in one provider-configuration step. Store the secret only in the APEX credential store; never put it in APEXlang, SQL, command output, or logs. The automated APEXlang provider choices are the providers supported by the current APEXlang grammar: OCI Generative AI, OpenAI, Cohere, Google Gemini, and OpenAI-compatible APIs. OCI requires its own credential fields and must stop for manual configuration rather than pretending an API key is sufficient.
- Use separate platform folders only when the implementation requires different scripts, Compose files, or environment behavior; documentation-only differences belong in the shared Markdown module. Ask whether the host is macOS, Linux, Windows, or Windows + WSL2 before applying platform-specific instructions.
- Use `ghcr.io/gvenzl/oracle-free:latest` for the regular Database Free image and `container-registry.oracle.com/database/ords:latest` for ORDS. Keep `ORACLE_FREE_IMAGE` and `ORDS_VERSION` in `skills/apex-gen-dev-ecosystem/env/env.playground`, ignore any local `.env`, and the Compose fallbacks aligned with these tags. Record the actual image digests in the installation log to identify the releases used.
- Download the complete APEX 26.2 distribution separately from Oracle. Before starting ORDS, verify that the mounted distribution reports `26.2` in `apex/images/apex_version.txt`. `APEX_VERSION` records the target version; changing it does not download APEX or upgrade an existing database installation.
- Keep the public Oracle-augmented ONNX model outside version control under `workdir/onnx/`; use `db/download-onnx-model.sh`, check for an existing file first, and mount it read-only at `/opt/oracle/onnx` for the database initialization scripts.
- Use the ignored root `workdir/` for local uploads, extracted packages, and temporary working files. Use the ignored root `logs/` for local validation, diagnostics, and runtime logs. Never commit or synchronize their contents.
- Preserve the complete APEX mount at `${APEX_HOST_DIR:-./apex}:/opt/oracle/apex:ro`; do not reduce it to only `images/` unless the user explicitly requests a different ORDS-only workflow.
- Keep the optional browser-based VS Code resources under `vscode/`: `vscode.env` plus the two operational scripts. Keep the user-facing quick start in the root `README.md` and the article documentation in `docs/`; do not duplicate it with a nested README. Use the official multi-architecture `ghcr.io/coder/code-server` image, bind it to localhost by default, and keep its configuration and extensions in named volumes.
- Keep the Oracle SQL Developer for VS Code `.vsix` outside version control under `workdir/vscode/`. Resolve the newest public platform-matching package from Oracle's official download page, verify its published SHA-256 checksum, and let the VS Code container install the newest matching local package at startup. Treat the SQLcl runtime and JDK bundled inside that extension as the SQLcl source for VS Code terminal and APEXlang work; do not download a duplicate SQLcl package unless the extension no longer provides it.
- Treat `apex/configure_genai_service.sh` as the only automated external-provider secret entry point. It may ask for a provider and masked API key, patch a disposable local APEXlang copy, import the app, and set the credential. Remove the disposable copy on exit and never log the key.

## Change safety and overwrite protection

- Before creating or changing any Compose file, environment file, service, image reference, volume, network, script, image asset, or documentation component, check whether the exact path or component already exists.
- Never silently overwrite an existing file or replace an existing playground component. If one exists, report the exact path or component, summarize its current role, and ask the user whether it should be preserved, updated, or replaced before making a conflicting change.
- Before importing an APEX application, check whether the selected application ID already exists. If it does, do not update it silently: show the application name and require an explicit update/replace decision. Preserve existing APEX credentials and never reset them as part of a routine import.
- For an existing Compose setup, inspect `compose.yml`, `podman-compose config`, `podman-compose ps` or their docker-related equivalents, related containers, ports, networks, and volumes before proposing changes. Prefer a minimal additive patch that preserves unrelated services and settings.
- Provide `skills/apex-gen-dev-ecosystem/env/env.playground` to the docker or podman compose command to ensure all necessary environment variables are present
- Treat running containers and named volumes as stateful user data. Never remove containers, volumes, or networks, and never run `podman-compose down -v`, without explicit user confirmation for that exact reset.
- If the resolved Database Free image differs from the image associated with an existing database volume, stop and report the version change before starting the container; do not silently upgrade a stateful database volume.
- Before writing to `workdir/` or `logs/`, check whether the target already exists. Prefer unique, timestamped filenames or append-only logging; never silently overwrite an existing upload, artifact, or log.
- Redact passwords, registry tokens, connection strings containing credentials, and other secrets before writing diagnostics to `logs/`.
- Keep the installation log local and ignored. Use it to report the complete run at the end, including successful phases, skipped actions, and the exact blocker if the run stops.
- When a requested change conflicts with existing content, stop at the conflict and present the available choices instead of resolving the conflict by assumption.

## Tool installation and system changes

- Check first whether Podman Desktop, Podman, and the required Compose provider are already installed and usable on the host.
- If the podman based toolchain is not found, check for Docker and docker compose
- If a required tool is missing, explain the exact tool, target platform, official installation source, expected permissions, and likely system changes before asking the user for explicit confirmation.
- Never install Podman Desktop, Podman, Compose tooling, WSL2, virtualization components, or related system dependencies silently. The same applies to the docker toolchain: never install any of these silently
- After confirmation, use the official Podman installation path or the host's trusted package manager, then verify the installation with version and runtime checks before changing the playground. Substitute podman with docker if podman is not available
- Treat changes to existing Podman machines, virtualization settings, containers, networks, and volumes as separate state changes; ask for confirmation before making them.

## Downloads and confirmation gates

- Every download is a state-changing action. Identify its component, version, source URL or registry, expected file/image, and proposed destination directory in the consolidated installation plan.
- Prefer the ignored root `workdir/` for downloaded archives, installers, and temporary extraction. Include the exact destination directory in the consolidated confirmation.
- Check whether the destination directory or target file already exists before presenting the plan. Show all conflicts together and request a decision for each only when their required actions differ; never overwrite anything silently.
- After the consolidated confirmation, do not ask again before each listed download. Do not invoke `curl`, `wget`, `gh`, `podman pull`, package-manager downloads, or installers before that explicit confirmation.
- After downloading, verify the file type, version, size or checksum when available, and record a concise redacted result in `logs/` if useful. Do not commit the downloaded artifact.
- A free or no-cost distribution does not require a paid-license workflow. Do not invent a purchase or subscription step; if the official registry or download source presents authentication or terms acceptance, stop and show the prompt instead of accepting it silently.

## Operating workflow

1. Inspect the current README, relevant Markdown document, Compose file if applicable, `skills/apex-gen-dev-ecosystem/env/env.playground`, existing playground components, installed Podman or Docker tooling, and `git status` before changing anything.
2. Identify and confirm the host platform before choosing commands, path syntax, or Docker/Podman Desktop/WSL2 guidance.
3. Check the requested version against the linked article and authoritative Oracle or upstream image documentation. The article URL may retain an older title slug while the page has newer version notes.
4. For documentation work, write an original GitHub-oriented explanation with concise code snippets, source links, warnings, and runnable commands. Do not reproduce the article verbatim.
5. For implementation work, preserve the core two-service topology: `oraclefree` on the Compose network and `ords` depending on the database healthcheck. Treat VS Code as an optional third service and do not start it until the core runtime passes its health and endpoint checks.
6. When the APEX application is included, validate the APEXlang source, import it after the core runtime check, then configure the selected GenAI provider. Before exporting, read [APEXlang export guidance](apex/APEXlang_export.md). Use `apex/export_apex_gendev_sql.sh` only after a successful live import and application verification to generate both official SQL and APEXlang exports; do not hand-author a substitute and call it an official export.
7. When adding article visuals, put them in `images/`, add meaningful filenames and alt text, and update `images/README.md` with attribution. Do not include the APEX software archive.
8. Validate Markdown changes with link/path checks and `git diff --check`. When Compose is part of the change, run the Compose provider's config validation; do not introduce build automation unless the user explicitly asks for executable automation.
9. Report any steps that require Oracle login, an official terms prompt, a separately downloaded APEX package, or a destructive volume reset.

## Change guidance

- Prefer documenting the underlying `podman-compose` or `docker compose` commands directly in the article; keep runtime automation separate from the documentation layer.
- Keep `ORACLE_FREE_IMAGE`, `ORACLE_PASSWORD`, `ORACLE_PWD`, `APP_USER`, `APP_USER_PASSWORD`, `ONNX_HOST_DIR`, `CONN_STRING`, `DB_HOST_PORT`, `HOST_PORT`, `ORDS_VERSION`, `APEX_HOST_DIR`, `VSCODE_VERSION`, `VSCODE_PASSWORD`, `VSCODE_HOST_PORT`, `VSCODE_WORKSPACE_DIR`, and `SQLDEV_VSIX_DIR` in `skills/apex-gen-dev-ecosystem/env/env.playground` aligned with `compose.yml`.
- Do not require an API key for the initial demo database. The seed data uses the database-resident ONNX embedding model and runs without an external AI provider. Add provider credentials only when a later module introduces external text generation or another remote model, and keep them in the local `../skills/apex-gen-dev-ecosystem/env/env.playground` or a secret provider.
- For the VS Code container, explain that code-server is a browser-based VS Code-compatible editor, that its default extension gallery differs from Microsoft's marketplace, and that its local password must be changed before use.
- For SQL Developer `.vsix` updates, use the dedicated updater under `vscode/`, ask for the destination and continuation before downloading, preserve older packages, and never silently overwrite a same-named file with a different checksum.
- For macOS, Linux, and Windows, prefer the repository-relative `./apex` path. Use an absolute path only when the APEX distribution is stored outside the repository, and document the active `HOST_PLATFORM`.
- Database password variables only affect a fresh database volume. Explain this before suggesting `podman-compose down -v`.
- Treat `db/init/` as first-initialization content, not as a migration mechanism. If an existing database volume is detected, report that the seed scripts will not be replayed automatically and offer a separately confirmed, non-destructive execution path or a deliberate new-volume reset.
- After ORDS is healthy, apply `db/ords/01_ords_rag_api.sql` when the grounding demo is included in the approved plan. Verify the authenticated retrieval endpoint before moving to the VS Code phase.
- Use `podman-compose ps`, `podman-compose logs -f oraclefree`, and `podman-compose logs -f ords` as the first diagnostics.
- Do not introduce legacy version targets into this repository. The supported matrix is Oracle AI Database 26ai Free through `ghcr.io/gvenzl/oracle-free:latest`, APEX 26.2, ORDS through `container-registry.oracle.com/database/ords:latest`, and SQLcl 26.2+; update all related docs and image references together when the 26ai matrix changes.

## Expected deliverable

A finished change should leave the repository understandable to a new developer: a clear README, executable commands, safe defaults, no committed credentials, and source attribution for article-derived material. If the request cannot be fully executed because an Oracle download or registry login is required, implement everything that can be verified locally and identify the remaining manual step precisely.
