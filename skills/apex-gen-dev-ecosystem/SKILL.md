---
name: apex-gen-dev-ecosystem
description: Guide a new user through installing and operating the Oracle APEX Gen Dev Ecosystem, and build, document, validate, and evolve its containerized Podman/Oracle Database Free/ORDS/APEX workflow.
metadata:
  short-description: Operate the APEX Gen Dev Ecosystem
---

# APEX GEN DEV ECOSYSTEM

Use this skill when a task concerns this repository's local APEX playground, its executable Podman Compose workflow, its article-derived documentation, or its reusable setup guidance.

## Guided first-run onboarding

When a new user says `Please install APEX Gen Dev`, treat it as a complete guided installation request. The user should not need to know the commands or repository structure.

- Start by detecting the host platform, current working directory, installed Podman tooling, existing Compose files, containers, volumes, local `.env`, APEX directory, and the repository state.
- Explain the planned stages in plain English: prerequisites, destination directories, configuration, image/package downloads, Compose validation, database startup, ORDS startup, and APEX verification.
- Ask for the target directory and explicit confirmation before every download or installer action, following the download gates below. Ask separately before replacing existing files or changing existing containers, machines, networks, or volumes.
- Guide the user one safe step at a time. After each state-changing step, verify the result and write only redacted diagnostics to `logs/` when useful.
- Continue until the playground is either verified and reachable or a precise external prerequisite blocks progress. Never claim completion from configuration validation alone.

## Repository contract

- Treat `README.md`, `docs/`, `compose.yml`, `.env.example`, and `images/` as the user-facing setup surface.
- Keep the documentation modular: the Developer Playground article belongs in `docs/apex-developer-playground.md`; future database and APEX application articles should get their own Markdown files.
- Keep shared article/runtime resources together under `skills/apex-gen-dev-ecosystem/env/`; document macOS and Windows differences in `env/apex-playground-runtime.md`.
- Use `apex-playground-runtime` for the shared local platform/runtime layer. Read `env/apex-playground-runtime.md` when host paths or the boundary between runtime, database, and APEX app are relevant.
- Keep `env/db.env` and `env/apex_app.env` as safe, tracked templates with placeholders only; never replace them with real credentials. The active local `.env` remains the secret-bearing, ignored runtime file.
- Use separate platform folders only when the implementation requires different scripts, Compose files, or environment behavior; documentation-only differences belong in the shared Markdown module.
- Keep the repository reproducible: use explicit image versions and update them deliberately, with the source and date recorded in the README.
- The APEX distribution is downloaded separately from Oracle. Never add `apex/` or credentials from `.env` to version control.
- Use the ignored root `workdir/` for local uploads, extracted packages, and temporary working files. Use the ignored root `logs/` for local validation, diagnostics, and runtime logs. Never commit or synchronize their contents.
- Preserve the complete APEX mount at `${APEX_HOST_DIR:-./apex}:/opt/oracle/apex:ro`; do not reduce it to only `images/` unless the user explicitly requests a different ORDS-only workflow.
- Keep secrets in `.env` or a future secret-provider mechanism, never in tracked files or command examples that would be committed.

## Change safety and overwrite protection

- Before creating or changing any Compose file, environment file, service, image reference, volume, network, script, image asset, or documentation component, check whether the exact path or component already exists.
- Never silently overwrite an existing file or replace an existing playground component. If one exists, report the exact path or component, summarize its current role, and ask the user whether it should be preserved, updated, or replaced before making a conflicting change.
- For an existing Compose setup, inspect `compose.yml`, `.env`, `podman-compose config`, `podman-compose ps`, related containers, ports, networks, and volumes before proposing changes. Prefer a minimal additive patch that preserves unrelated services and settings.
- Treat running containers and named volumes as stateful user data. Never remove containers, volumes, or networks, and never run `podman-compose down -v`, without explicit user confirmation for that exact reset.
- Before writing to `workdir/` or `logs/`, check whether the target already exists. Prefer unique, timestamped filenames or append-only logging; never silently overwrite an existing upload, artifact, or log.
- Redact passwords, registry tokens, connection strings containing credentials, and other secrets before writing diagnostics to `logs/`.
- When a requested change conflicts with existing content, stop at the conflict and present the available choices instead of resolving the conflict by assumption.

## Tool installation and system changes

- Check first whether Podman Desktop, Podman, and the required Compose provider are already installed and usable on the host.
- If a required tool is missing, explain the exact tool, target platform, official installation source, expected permissions, and likely system changes before asking the user for explicit confirmation.
- Never install Podman Desktop, Podman, Compose tooling, WSL2, virtualization components, or related system dependencies silently.
- After confirmation, use the official Podman installation path or the host's trusted package manager, then verify the installation with version and runtime checks before changing the playground.
- Treat changes to existing Podman machines, virtualization settings, containers, networks, and volumes as separate state changes; ask for confirmation before making them.

## Downloads and confirmation gates

- Every download is a state-changing action and requires a destination decision before it starts. Identify the component, version, source URL or registry, expected file/image, and proposed destination directory.
- Prefer the ignored root `workdir/` for downloaded archives, installers, and temporary extraction. Ask the user to confirm or change the exact destination directory before downloading.
- Check whether the destination directory or target file already exists. If it does, show the conflict and ask separately whether to preserve, replace, or use another destination; never overwrite it silently.
- After the destination is confirmed, ask whether to continue with the download. Do not invoke `curl`, `wget`, `gh`, `podman pull`, package-manager downloads, or installers before the user explicitly confirms.
- After downloading, verify the file type, version, size or checksum when available, and record a concise redacted result in `logs/` if useful. Do not commit the downloaded artifact.
- A free or no-cost distribution does not require a paid-license workflow. Do not invent a purchase or subscription step; if the official registry or download source presents authentication or terms acceptance, stop and show the prompt instead of accepting it silently.

## Operating workflow

1. Inspect the current README, relevant Markdown document, Compose file if applicable, `.env.example`, existing playground components, installed Podman tooling, and `git status` before changing anything.
2. Check the requested version against the linked article and authoritative Oracle or upstream image documentation. The article URL may retain an older title slug while the page has newer version notes.
3. For documentation work, write an original GitHub-oriented explanation with concise code snippets, source links, warnings, and runnable commands. Do not reproduce the article verbatim.
4. For implementation work, keep the two-service topology: `oraclefree` on the Compose network and `ords` depending on the database healthcheck.
5. When adding article visuals, put them in `images/`, add meaningful filenames and alt text, and update `images/README.md` with attribution. Do not include the APEX software archive.
6. Validate Markdown changes with link/path checks and `git diff --check`. When Compose is part of the change, run the Compose provider's config validation; do not introduce build automation unless the user explicitly asks for executable automation.
7. Report any steps that require Oracle login, an official terms prompt, a separately downloaded APEX package, or a destructive volume reset.

## Change guidance

- Prefer documenting the underlying `podman-compose` commands directly in the article; keep runtime automation separate from the documentation layer.
- Keep `ORACLE_PASSWORD`, `ORACLE_PWD`, `CONN_STRING`, `DB_HOST_PORT`, `HOST_PORT`, `ORDS_VERSION`, and `APEX_HOST_DIR` in `.env.example` aligned with `compose.yml`.
- For macOS and Windows, prefer the repository-relative `./apex` path. Use an absolute path only when the APEX distribution is stored outside the repository, and document the active `HOST_PLATFORM`.
- Database password variables only affect a fresh database volume. Explain this before suggesting `podman-compose down -v`.
- Use `podman-compose ps`, `podman-compose logs -f oraclefree`, and `podman-compose logs -f ords` as the first diagnostics.
- If the user asks for the older 23ai/APEX 24.2 setup, do not silently mix it with the current 26ai/APEX 26.1 files; state which version matrix is being targeted and update all related docs and image references together.

## Expected deliverable

A finished change should leave the repository understandable to a new developer: a clear README, executable commands, safe defaults, no committed credentials, and source attribution for article-derived material. If the request cannot be fully executed because an Oracle download or registry login is required, implement everything that can be verified locally and identify the remaining manual step precisely.
