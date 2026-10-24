# 🚀 APEX Gen Dev Ecosystem

Modular GitHub documentation and executable building blocks for a local Oracle APEX Gen Dev ecosystem.

<a href="videos/gendevrealms.mp4">
  <img src="images/gendevrealms-modern.png" alt="The modern APEX GenDev Ecosystem" width="80%">
</a>

[▶️ Open `gendevrealms.mp4`](videos/gendevrealms.mp4)


## 🧭 Guided installation for new users

You do not need to know Podman, Compose, Oracle Database, or command-line tools to get started. 
Ask your favorite agent like Codex to do the whole setup for you:

> <span style="color: #0067B9; font-size: 130%;"><strong>Please install APEX Gen Dev</strong></span>

The guided setup detects the platform and existing runtime automatically, prepares repository configuration, downloads required packages, and starts Oracle Database, ORDS/APEX, VS Code, and the local `llama.cpp`/IBM Granite model. It verifies the model endpoint and any existing local APEX AI service. A fresh workspace service is imported together with the application through SQLcl; both are verified afterward. Setup never opens a browser; it reports success only after App 100's AI service assignment is verified through a supported command or public API. The run is recorded in a redacted file under `workdir/logs/`; setup does not ask which AI provider to use.

The scripts live under [`skills/apex-gen-dev-ecosystem/`](skills/apex-gen-dev-ecosystem/):

| Directory | Responsibility | Entry point or contract |
| --- | --- | --- |
| `env/` | Install and reset the complete environment | `env_install_playground.sh`, `env_reset_playground.sh` |
| `apex/` | Generate, validate, import and export the application | `apex_import_application.sh`, `apex_application_spec.md` |
| `db/` | Database initialization, ONNX model and optional ORDS API | `init/`, `db_download_onnx_model.sh` |
| `vscode/` | Editor startup, SQL Developer download and bundled SQLcl | `vscode_download_sql_developer_vsix.sh` |
| `tests/` | Optional development checks, separate from runtime verification | `test_playground.py` |

Run all development tests from the repository root with
`python3 -m unittest discover -s skills/apex-gen-dev-ecosystem/tests`.

## 🎯 Supported version matrix

This repository targets the current 26ai playground stack only:

| Component | Supported target |
| --- | --- |
| Oracle AI Database Free | 23.26.3 or `ghcr.io/gvenzl/oracle-free:latest` |
| Oracle APEX | 26.2 |
| Oracle REST Data Services | 26.3.0 or `container-registry.oracle.com/database/ords:latest` |
| SQLcl | 26.3.0 |

The APEX application uses APEX 26.2 AI Agents, agent-aware `APEX_AI.GENERATE`, and Natural-Language Interactive Report search. Use the `latest` container image tags configured for Database Free and ORDS.

## 🧑‍💻 Browser-based VS Code

The Compose stack includes a browser-based VS Code environment powered by [code-server](https://github.com/coder/code-server). Start it after the core Oracle AI Database 26ai/ORDS/APEX 26.2 runtime is healthy. `llama.cpp` runs on a separate private network shared only with the database; VS Code is not attached to that network. The environment and model endpoint are verified before app generation. A missing workspace AI service is imported with the app and verified afterward.

1. Use the existing `skills/apex-gen-dev-ecosystem/env/env.playground` from the core setup. 
2. Download the latest public Oracle SQL Developer for VS Code `.vsix` into `workdir/downloads/vscode/`:

   ```bash
   sh skills/apex-gen-dev-ecosystem/vscode/vscode_download_sql_developer_vsix.sh
   ```

3. Start the editor:

   ```bash
   sh skills/apex-gen-dev-ecosystem/env/env_run_compose.sh up -d vscode
   ```

4. Open <http://127.0.0.1:28443> in your browser. This non-production playground uses `ChangeMe_VSCode_12345` for all logins.

The editor is bound to localhost by default and opens the dedicated scratch workspace at `workdir/projects/`, mounted at `/home/coder/project`. A copy of the [Playground how-to](docs/howto_work_with_playground.md) is placed there for users. The repository root and its `.git` directory are not mounted, so the editor cannot inspect or push repository branches. The workspace is shared by users of this local VS Code instance and is not a per-user private directory. Its contents are ignored by Git. VS Code configuration, extensions, and the protected database credential store are kept in the named volumes `vscode_config`, `vscode_data`, and `vscode_dbtools`. The container installs the newest matching Oracle SQL Developer `.vsix` found in `workdir/downloads/vscode/` at startup. Code-server starts with workspace trust disabled so the extension is enabled without a manual Trust/Enable click. Startup also creates or refreshes a `GENDEV Playground` connection for the `GENDEV` schema in `FREEPDB1`, saving the configured database password to SQLcl's protected DBTools credential store in the `vscode_dbtools` volume. The extension bundles the matching SQLcl runtime and JDK; the startup script exposes the bundled `sql` command in VS Code terminal sessions, so no separate SQLcl download is required. The operational scripts and environment template are kept in the [`vscode/` resource directory](skills/apex-gen-dev-ecosystem/vscode/).

The image is pinned to `ghcr.io/coder/code-server:4.137.0-39`, checked against the official Coder container registry on 2026-09-18. This is a browser-based VS Code-compatible editor, not the Microsoft desktop application; its extension gallery is documented by the upstream project.

## 🗄️ Phase 1 database demo

The core database phase also includes a small sample schema for the Gen Dev data and AI grounding stream:

`Database tables → in-database ONNX embeddings → vector search → optional ORDS retrieval API`

The schema and sample data are mounted from [`db/init/`](skills/apex-gen-dev-ecosystem/db/init/) and run automatically only when the named database volume is initialized for the first time. They include departments, customers, products, orders, knowledge sources, documents, chunks, a 384-dimensional vector column, an HNSW vector index, and validation views. The sample chunks are embedded inside Oracle using the public Oracle-augmented `all-MiniLM-L12-v2` ONNX model, so no API key is required.

The model is downloaded to the ignored [`workdir/downloads/onnx/`](workdir/downloads/onnx/) directory with [`db_download_onnx_model.sh`](skills/apex-gen-dev-ecosystem/db/db_download_onnx_model.sh) before the first database start. The model artifact is never committed.

The optional authenticated ORDS retrieval endpoint is kept separately in [`db/ords/010_db_ords_rag_api.sql`](skills/apex-gen-dev-ecosystem/db/ords/010_db_ords_rag_api.sql) and must be applied after ORDS is healthy. It accepts a text query, creates the query embedding inside Oracle, and returns retrieved context. It does not call an external AI provider or require an API key.

## 🤖 Phase 2: APEX GenDev application

After the complete database, ORDS/APEX, VS Code, and llama.cpp model endpoint are healthy, the installer ensures that the APEX workspace `GENDEV` exists and is mapped to the application parsing schema `GENDEV`, then creates the APEX workspace user `GENDEV` if needed. It creates or imports the local APEXlang application from `workdir/projects/apex-gendev-ecosystem/` through the `GENDEV` database account into workspace `GENDEV`. Setup never opens a browser and reports completion only after a supported command or public API assigns `Local Granite Playground` in the application's AI attributes and verifies the setting. The APEX workspace login and database username are both `GENDEV`. The Git-ignored directory is the only app source location. Setup does not ask which provider to configure.

Validate the source from the repository root; the helper uses bundled SQLcl inside VS Code:

```bash
bash skills/apex-gen-dev-ecosystem/apex/apex_validate_application.sh
```

Run the complete, non-destructive installer from the repository root:

```bash
sh skills/apex-gen-dev-ecosystem/env/env_install_playground.sh
```

For an app-only reimport of validated existing source, use the prescribed importer, including its metadata and native HTTP search tests:

```bash
sh skills/apex-gen-dev-ecosystem/apex/apex_import_application.sh
```

Missing canonical source is generated from an official SQLcl starter and the maintained specification. Setup requires neither a previous export nor an app ZIP. A completed run requires `dev` to return eight rendered results through the authenticated native Search region, followed by a checked official SQL/APEXlang export. Browser appearance is not visually tested.

The local IBM Granite 4.1 3B model is part of the standard environment setup. It is in the generally approvable IBM Granite 4.1 family in Oracle's internal AI model policy. The official `llama.cpp` server image runs from GHCR and downloads IBM's official GGUF model from Hugging Face directly into a Compose-managed volume. To start or recover that service independently:

```bash
sh skills/apex-gen-dev-ecosystem/env/env_run_compose.sh up -d llama
sh skills/apex-gen-dev-ecosystem/env/env_run_compose.sh logs --follow llama
```

The runtime and model remain inside Compose: model files are stored in the named `granite_model_cache` volume, no host directory is mounted into the AI container, and no AI port is published on the host. The private AI network is shared only with the database; VS Code cannot reach it. The workspace-level **Generic (OpenAI API Compatible)** service in APEX uses Endpoint URL `http://llama:8080/v1`, Provider API `Responses`, and the model ID returned by `GET /v1/models`. The playground service is named `Local Granite Playground` with Static ID `LOCAL_GRANITE` and no API credential. APEX 26.2 supports the OpenAI-compatible Responses API, which `llama.cpp` serves. Setup verifies the service in APEX's public workspace-service catalog; it does not claim an APEX Test Connection unless one was actually performed. Never open a browser during setup or edit APEX internal metadata. App 100's service assignment must be verified through a supported SQLcl/APEXlang or public API path before reporting completion. The Granite 4.1 family is listed as generally approvable in the internal AI model policy; follow the full policy and applicable approval requirements. For more substantial AI work, configure an approved workspace-level provider and select it for the app. Enter provider secrets only in APEX's credential fields. The database ONNX/vector-search features do not depend on an external provider. See [Oracle's APEX 26.2 configuration guide](https://docs.oracle.com/en/database/oracle/apex/26.2/apxdc/configuring-generative-ai-service.html), the [official llama.cpp container documentation](https://github.com/ggml-org/llama.cpp/blob/master/docs/docker.md), and [IBM's Granite 4.1 GGUF model](https://huggingface.co/ibm-granite/granite-4.1-3b-GGUF).

The local `.apx` files in `workdir/projects/apex-gendev-ecosystem/` are the only maintained app source. After a successful live import, [`apex_export_application.sh`](skills/apex-gen-dev-ecosystem/apex/apex_export_application.sh) stores timestamped SQL exports under `workdir/projects/sql_export/` and refreshes the single APEXlang source in place.

## 🛠️ Advanced: create additional applications

This repository contains the complete first Playground application and does not require another repository to install or run it. When you want to create additional APEX applications or extend the database beyond the included demo, you can optionally use the public Oracle APEX/APEXlang and Database skills available in your Codex environment.

Keep the following boundary:

- Use this repository for the stable Playground runtime, the included database, and the canonical APEX GenDev application.
- Use the public APEX/APEXlang skill for new application generation, additional pages, and larger application design work.
- Use the public Database skill for advanced schema design, migrations, performance, security, and additional Oracle features.
- Keep new applications in their own source directory or repository. Do not overwrite the canonical application under `skills/apex-gen-dev-ecosystem/apex/`.
- If the public skills are unavailable or changing during their redesign, use the official Oracle documentation as the fallback. The Playground installation remains independent.

## 📚 Documentation

- [🧑‍💻 How to Work with the Playground](docs/howto_work_with_playground.md) – service sign-ins, database connections, SQL, and APEXlang starter commands
- [🗄️ Demo database scripts](skills/apex-gen-dev-ecosystem/db/) – schema, sample data, vector search, and optional ORDS retrieval
- [📱 APEX GenDev app setup](skills/apex-gen-dev-ecosystem/apex/) – APEXlang validation/import scripts and application guidance; the local app source is kept only in `workdir/projects/apex-gendev-ecosystem/`

This README covers installation and reset, the how-to covers daily use, and the
project skills define the required installation and verification workflow.

## APEX administration

For instance administration, open <http://localhost:28181/ords/apex_admin>
(use the configured `HOST_PORT` if changed). Sign in to workspace `INTERNAL`
as `ADMIN`. The local non-production setup synchronizes its password to
`ChangeMe_VSCode_12345`. The installer already provisions workspace `GENDEV`;
ordinary application development uses the `GENDEV` account rather than `ADMIN`.

## 🗂️ Local-only directories

- `workdir/` – local uploads, extracted packages, temporary files, and persistent attempt logs under `workdir/logs/`

Both directories are intentionally ignored by Git and must never contain committed credentials or secrets. Empty directories are not tracked by Git, so they may need to be recreated after a fresh clone.

## 🧹 Remove the local environment

To remove the APEX Gen Dev runtime and its local downloads, run:

```bash
sh skills/apex-gen-dev-ecosystem/env/env_reset_playground.sh
```

The script shows the configured Compose project and asks three questions before removing anything:

1. `Delete old logs? [y/N]`
2. `Really delete the local generated APEX app? [y/N]`
3. `Delete downloads, including the APEX package? [y/N]`

Press Enter to keep that category. After all three answers, the reset removes only this project's containers, networks, and named volumes, including the database and llama model data, then performs the selected local cleanup. The app question applies only to `workdir/projects/apex-gendev-ecosystem/`; other projects, SQL exports, and the workspace guide are kept. The deployed database app is removed with the database volume regardless of the local-source choice. The new reset log is always kept. Repository source, configuration, legacy `apex/`, images, and unrelated containers and volumes, including `db2601free`, are preserved. Incomplete input cancels the reset before anything is removed. Installation does not run a reset automatically.

## 📁 Repository structure

This overview shows only directories that are not ignored by `.gitignore`, at three levels.

```text
.
├── docs/
├── images/
├── skills/
│   └── apex-gen-dev-ecosystem/
│       ├── agents/
│       ├── apex/
│       ├── db/
│       ├── env/
│       └── vscode/
└── videos/
```

## 🔗 Source

The playground originated from [Sonja Meyer's Medium article about the Developer Playground](https://medium.com/@sonja.meyer/do-it-yourself-updated-developer-playground-for-oracle-23ai-apex-24-2-ords-68c872fe4362). The database grounding module follows the [Oracle AI Vector Search ONNX model guidance](https://docs.oracle.com/en/database/oracle/oracle-database/26/vecse/import-pretrained-models-onnx-format-vector-generation-database.html).
