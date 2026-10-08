# 🚀 APEX Gen Dev Ecosystem

Modular GitHub documentation and executable building blocks for a local Oracle APEX Gen Dev ecosystem.

## 🎯 Supported version matrix

This repository targets the current 26ai playground stack only:

| Component | Supported target |
| --- | --- |
| Oracle AI Database Free | 23.26.3 or `ghcr.io/gvenzl/oracle-free:latest` |
| Oracle APEX | 26.2 |
| Oracle REST Data Services | 26.3.0 or `container-registry.oracle.com/database/ords:latest` |
| SQLcl | 26.3.0 |

The APEX application uses APEX 26.2 AI Agents, agent-aware `APEX_AI.GENERATE`, and Natural-Language Interactive Report search. Use the `latest` container image tags configured for Database Free and ORDS.

## 🧭 Guided installation for new users

You do not need to know Podman, Compose, Oracle Database, or command-line tools to get started. Say:

> Please install APEX Gen Dev

The guided setup will:

1. Ask whether you are using macOS, Linux, Windows, or Windows + WSL2, then adapt the commands and host paths.
2. Check whether Podman, Compose, containers, volumes, and required files already exist.
3. Present one concise plan covering destinations, configuration, prerequisites, downloads, and both startup phases.
4. Ask once for confirmation of the listed non-destructive actions.
5. Install missing prerequisites, prepare the configuration and APEX directory, and perform the approved downloads without repeating the same confirmation.
6. Start the core `oraclefree` + ORDS + complete APEX environment first.
7. Verify the database health, ORDS, and APEX endpoints before continuing.
8. Import the version-controlled APEX GenDev application and, if requested, configure one external GenAI provider.
9. Only after the core runtime and APEX application are healthy, download the SQL Developer extension and start the optional VS Code Compose service.
10. Stop only for conflicts, destructive actions, Oracle login/terms, missing credentials, or another unexpected prerequisite.

The setup is designed to be transparent and fast: all routine questions are collected during the initial preflight, the complete planned action set is shown before the system changes, and the approved stages then run without repetitive prompts. Each run is recorded in a new redacted file under `logs/`.

## 🎥 Project video

[![The modern APEX GenDev Ecosystem](images/gendevrealms-modern.png)](videos/gendevrealms.mp4)

[▶️ Open `gendevrealms.mp4`](videos/gendevrealms.mp4)

## 🧑‍💻 Optional browser-based VS Code

The Compose stack includes an optional browser-based VS Code environment powered by [code-server](https://github.com/coder/code-server). It must be started only after the [core Oracle AI Database 26ai/ORDS/APEX 26.2 runtime](docs/apex-developer-playground.md) and the APEX GenDev application are healthy and reachable. It joins the same Compose network as Oracle AI Database 26ai Free and ORDS, so it can be used as the development workspace for the playground.

1. Use the existing `.env` created during the core setup. If it does not exist, copy [`.env.example`](.env.example) to `.env` without overwriting another file.
2. Change `VSCODE_PASSWORD` in `.env` to a private local password.
3. Download the latest public Oracle SQL Developer for VS Code `.vsix` into the ignored `workdir/` directory:

   ```bash
   sh skills/apex-gen-dev-ecosystem/vscode/update-sql-developer-vsix.sh
   ```

4. Start the editor:

   ```bash
   podman-compose up -d vscode
   ```

5. Open <http://127.0.0.1:8443> in your browser and sign in with the configured password.

The editor is bound to localhost by default and mounts the repository at `/home/coder/project`. Its configuration and extensions are kept in the named volumes `vscode_config` and `vscode_data`. The container installs the newest matching Oracle SQL Developer `.vsix` found in `workdir/vscode/` at startup. That extension bundles the matching SQLcl runtime and JDK; the startup script exposes the bundled `sql` command in VS Code terminal sessions, so no separate SQLcl download is required. The operational scripts and environment template are kept in the [`vscode/` resource directory](skills/apex-gen-dev-ecosystem/vscode/).

The image is pinned to `ghcr.io/coder/code-server:4.137.0-39`, checked against the official Coder container registry on 2026-09-18. This is a browser-based VS Code-compatible editor, not the Microsoft desktop application; its extension gallery is documented by the upstream project.

## 🗄️ Phase 1 database demo

The core database phase also includes a small sample schema for the Gen Dev data and AI grounding stream:

`Database tables → in-database ONNX embeddings → vector search → optional ORDS retrieval API`

The schema and sample data are mounted from [`db/init/`](skills/apex-gen-dev-ecosystem/db/init/) and run automatically only when the named database volume is initialized for the first time. They include departments, customers, products, orders, knowledge sources, documents, chunks, a 384-dimensional vector column, an HNSW vector index, and validation views. The sample chunks are embedded inside Oracle using the public Oracle-augmented `all-MiniLM-L12-v2` ONNX model, so no API key is required.

The model is downloaded to the ignored [`workdir/onnx/`](workdir/onnx/) directory with [`download-onnx-model.sh`](skills/apex-gen-dev-ecosystem/db/download-onnx-model.sh) before the first database start. The model artifact is never committed.

The optional authenticated ORDS retrieval endpoint is kept separately in [`db/ords/01_ords_rag_api.sql`](skills/apex-gen-dev-ecosystem/db/ords/01_ords_rag_api.sql) and must be applied after ORDS is healthy. It accepts a text query, creates the query embedding inside Oracle, and returns retrieved context. It does not call an external AI provider or require an API key.

The database application user is `GENDEV` by default. Set both `APP_USER` and `APP_USER_PASSWORD` in the ignored local `.env` before the first database start. Database password and initialization variables affect only a new database volume.

## 🤖 Phase 2: APEX GenDev application

After the core Oracle AI Database 26ai/ORDS/APEX 26.2 runtime is healthy, import the version-controlled APEXlang application from [`skills/apex-gen-dev-ecosystem/apex/APEXlang_export/`](skills/apex-gen-dev-ecosystem/apex/APEXlang_export/). It includes an AI Agent-backed Assistant page, a natural-language Interactive Report, and a Knowledge Search page for the local database grounding sample.

Validate the source from the VS Code terminal, where the bundled SQLcl is available:

```bash
bash skills/apex-gen-dev-ecosystem/apex/validate_apexlang.sh
```

The SQLcl installer imports the APEXlang source into the currently connected parsing schema:

```bash
sql GENDEV@<service> @skills/apex-gen-dev-ecosystem/apex/install_apex_gendev.sql
```

To configure the external generative AI service, set `APEX_WORKSPACE`, `APEX_SCHEMA`, `APEX_APPLICATION_ID`, and a private `SQLCL_CONNECT_STRING`, then run:

```bash
bash skills/apex-gen-dev-ecosystem/apex/configure_genai_service.sh
```

The script checks the application ID first, asks once for the provider and hidden API key, and stores the key in the APEX credential store. It supports OpenAI, Cohere, Google Gemini, and OpenAI-compatible APIs; OCI Generative AI requires its OCI-specific credential fields in APEX. The database ONNX/vector-search features continue to work without an external API key.

The tracked `.apx` files are the maintainable source format in [`APEXlang_export/`](skills/apex-gen-dev-ecosystem/apex/APEXlang_export/). After a successful live import, [`export_apex_gendev_sql.sh`](skills/apex-gen-dev-ecosystem/apex/export_apex_gendev_sql.sh) creates both official formats in new timestamped directories under [`sql_export/`](skills/apex-gen-dev-ecosystem/apex/sql_export/) and `APEXlang_export/` without overwriting an earlier export.

## 🛠️ Advanced: create additional applications

This repository contains the complete first Playground application and does not require another repository to install or run it. When you want to create additional APEX applications or extend the database beyond the included demo, you can optionally use the public Oracle APEX/APEXlang and Database skills available in your Codex environment.

Keep the following boundary:

- Use this repository for the stable Playground runtime, the included database, and the canonical APEX GenDev application.
- Use the public APEX/APEXlang skill for new application generation, additional pages, and larger application design work.
- Use the public Database skill for advanced schema design, migrations, performance, security, and additional Oracle features.
- Keep new applications in their own source directory or repository. Do not overwrite the canonical application under `skills/apex-gen-dev-ecosystem/apex/`.
- If the public skills are unavailable or changing during their redesign, use the official Oracle documentation as the fallback. The Playground installation remains independent.

## 📚 Documentation

- [🧩 APEX Developer Playground](docs/apex-developer-playground.md) – GitHub adaptation of the linked Medium article
- [🗄️ Demo database scripts](skills/apex-gen-dev-ecosystem/db/) – schema, sample data, vector search, and optional ORDS retrieval
- [📱 APEX GenDev app source](skills/apex-gen-dev-ecosystem/apex/) – version-controlled APEXlang pages, AI Assistant, knowledge search, and SQLcl setup scripts

The articles are intentionally kept separate so that each module can be extended, tested, and later supplemented with executable scripts or Compose modules independently.

## 🗂️ Local-only directories

- `workdir/` – local uploads, extracted packages, and temporary working files
- `logs/` – local validation, diagnostic, and runtime logs

Both directories are intentionally ignored by Git and must never contain committed credentials or secrets. Empty directories are not tracked by Git, so they may need to be recreated after a fresh clone.

## 📦 Supporting files

- [`compose.yml`](compose.yml) – current container definition for Oracle AI Database 26ai Free, ORDS, and optional VS Code
- [`.env.example`](.env.example) – example configuration without real credentials
- [`images/`](images/) – locally stored article images and source notes
- [`videos/`](videos/) – project videos, including the GenDevRealms walkthrough
- [`skills/apex-gen-dev-ecosystem/`](skills/apex-gen-dev-ecosystem/) – dedicated Codex skill
  - [`db/`](skills/apex-gen-dev-ecosystem/db/) – repeatable demo schema, sample data, vector search, and optional ORDS retrieval API
    - `SKILL.md` – project-specific database workflow and safety contract
  - [`env/`](skills/apex-gen-dev-ecosystem/env/) – shared article/runtime module for macOS, Linux, and Windows
    - `apex-playground-runtime.md` – runtime-layer naming and boundaries
    - `db.env` – database configuration template
    - `apex_app.env` – APEX/ORDS/host-path template
  - [`vscode/`](skills/apex-gen-dev-ecosystem/vscode/) – browser-based VS Code resources and scripts
  - [`apex/`](skills/apex-gen-dev-ecosystem/apex/) – APEXlang application source, SQL/APEXlang export targets, and provider configuration scripts
    - `SKILL.md` – project-specific APEX application workflow and provider rules
    - `sql_export/` – official SQL exports generated from a live APEX application
    - `APEXlang_export/` – tracked `.apx` application source plus official APEXlang exports generated from a live APEX application

## 🔗 Source

The first documentation module is based on [Sonja Meyer's Medium article about the Developer Playground](https://medium.com/@sonja.meyer/do-it-yourself-updated-developer-playground-for-oracle-23ai-apex-24-2-ords-68c872fe4362). The database grounding module follows the [Oracle AI Vector Search ONNX model guidance](https://docs.oracle.com/en/database/oracle/oracle-database/26/vecse/import-pretrained-models-onnx-format-vector-generation-database.html).
