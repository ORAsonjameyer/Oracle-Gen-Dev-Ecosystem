# 🚀 APEX Gen Dev Ecosystem

Modular GitHub documentation and executable building blocks for a local Oracle APEX Gen Dev ecosystem.

<a href="videos/gendevrealms.mp4">
  <img src="images/gendevrealms-modern.png" alt="The modern APEX GenDev Ecosystem" width="80%">
</a>

[▶️ Open `gendevrealms.mp4`](videos/gendevrealms.mp4)

## 📦 What you get

A local Oracle APEX app with sample documents ready to search. You can find
passages by meaning, ask the AI assistant questions about those documents, or
upload your own PDFs. VS Code and SQLcl are included for when you want to
explore or change the app yourself.

## 👣 Your first 5 minutes

To set up the playground, ask your agent: **Please install APEX Gen Dev**.
Once setup is ready, use the app link from the installer:

1. Open **Vector Search**, enter `data ownership`, and press **Enter**. The
   results show passages related to your search.
2. Open **RAG Search**, select **Start chatting**, and ask: *What information
   should be traceable in a knowledge base?*

Both demos use the sample documents. You can try them without uploading a file.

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

### 🔍 Technology evaluation: agent integration

**Current decision:** Keep the Playground as a standalone
[Agent Skill](https://agentskills.io/specification). The skill describes the
workflow; Compose and the repository scripts perform the setup. This gives
people, CI jobs, and agents with terminal access the same installation path.

| Option | Advantages | Trade-offs |
| --- | --- | --- |
| **Standalone skill (current)** | Portable across compatible agents and editors; easy to version with the project; the scripts also work without an AI client. | Skill discovery varies by client. Local setup still needs terminal access and a supported container runtime. |
| [Codex plugin](https://learn.chatgpt.com/docs/plugins) | Makes the same skill easier to discover and install on supported Codex surfaces. | Adds client-specific packaging and maintenance. As the only entry point, it would reduce portability. |
| **MCP integration** | Could expose focused operations on a running Playground to compatible clients without shell access. | Adds a server to maintain and requires network access and permission management. It does not replace local setup. |

A Codex plugin remains an optional distribution path if there is demand. It
would bundle the existing skill and use the same scripts.

## 🎯 Supported version matrix

This repository targets the current 26ai playground stack only:

| Component | Supported target |
| --- | --- |
| Oracle AI Database Free | 23.26.3 or `ghcr.io/gvenzl/oracle-free:latest` |
| Oracle APEX | 26.2 |
| Oracle REST Data Services | 26.3.0 or `container-registry.oracle.com/database/ords:latest` |
| SQLcl | 26.3.0 |

The APEX application uses APEX 26.2 AI Agents and `APEX_AI.GENERATE`. Natural language support for an interactive report is a planned demo. See the [GenDev and APEXlang Demo Guide](docs/gendev-demo-guide.md) for coverage and acceptance criteria. Use the `latest` container image tags configured for Database Free and ORDS.

## 🧑‍💻 Browser-based VS Code

The installer starts [code-server](https://github.com/coder/code-server) and
sets up Oracle SQL Developer for VS Code. Once setup succeeds, open
<http://127.0.0.1:28443> or use the URL printed by the installer. The
**GENDEV Playground** connection and the bundled `sql` command are already
available in the editor. See the [Playground Quick Start](docs/playground-quick-start.md)
for sign-in details and example commands.

VS Code and the other Compose services share the same
[`env.playground`](skills/apex-gen-dev-ecosystem/env/env.playground) configuration.

The editor opens `workdir/projects/` at `/home/coder/project`. The repository
root and its Git metadata are outside that mount. Editor configuration,
extensions, and the DBTools credential store use Compose volumes.

## 🗄️ Phase 1 database demo

The canonical application stores uploaded documents in `DOCUMENTATION_TAB`,
chunks and embeddings in `DOC_CHUNKS`, and searches the `KNOWLEDGE_SEARCH` view.
Their definitions are in the local app's supporting-object installation script.
The separately installed `GENDEV.ALL_MINILM_L12_V2` ONNX model provides local
embeddings without an external API key. Existing documents and chunks must be
preserved on application updates.

## 🤖 Phase 2: APEX GenDev application

Once the services are ready, the installer provisions the `GENDEV` workspace
and schema mapping, imports App 100 as `GENDEV`, and verifies its local AI service.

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

### 🏗️ What a fresh setup creates

The skill runs the repository installer. On a fresh setup, SQLcl creates an
APEXlang starter and the generator applies the
[application specification](skills/apex-gen-dev-ecosystem/apex/apex_application_spec.md),
supporting-object SQL and image assets. The installer also renders the VS Code
guide from the repository template. You do not need to copy an existing
`workdir/projects/` folder into a fresh checkout.

| Local output | How it is created |
| --- | --- |
| `workdir/projects/apex-gendev-ecosystem/` | Generated and validated from a SQLcl starter when missing; existing source is preserved and checked. |
| `workdir/projects/howto_work_with_playground.md` | Rendered from the repository guide and playground settings. |
| `workdir/projects/sql_export/` | Created by the official export step after app verification. |

The workspace stays outside Git. User documents and separately created demo
files are local data. A fresh build restores the repository's sample data.
The staged source check can compile a new candidate without replacing the
working app. A full fresh installation through import and export, plus the
visual checks, is a separate acceptance run.

The local IBM Granite 4.1 3B model is part of the standard environment setup. It is in the generally approvable IBM Granite 4.1 family in Oracle's internal AI model policy. The official `llama.cpp` server image runs from GHCR and downloads IBM's official GGUF model from Hugging Face directly into a Compose-managed volume. To start or recover that service independently:

```bash
sh skills/apex-gen-dev-ecosystem/env/env_run_compose.sh up -d llama
sh skills/apex-gen-dev-ecosystem/env/env_run_compose.sh logs --follow llama
```

The model and its cache stay inside Compose. The database reaches the model on
a private network; VS Code is outside that network, and the model has no
published host port. The APEX workspace service `LOCAL_GRANITE` uses the
Responses API at `http://llama:8080/v1`. For details, see
[Oracle's APEX 26.2 configuration guide](https://docs.oracle.com/en/database/oracle/apex/26.2/apxdc/configuring-generative-ai-service.html)
and the [official llama.cpp container documentation](https://github.com/ggml-org/llama.cpp/blob/master/docs/docker.md).

The local `.apx` files in `workdir/projects/apex-gendev-ecosystem/` are the working app source. Durable app changes also belong in the specification and generator so a fresh checkout can reproduce them. After successful live import and verification, [`apex_export_application.sh`](skills/apex-gen-dev-ecosystem/apex/apex_export_application.sh) stores timestamped SQL exports under `workdir/projects/sql_export/` and refreshes the local APEXlang source in place.

## 🛠️ Advanced: create additional applications

The canonical application is local and Git-ignored; its tracked specification describes how to reconstruct it on a fresh installation. When you want to create additional APEX applications or extend the database beyond the included demo, you can optionally use the public Oracle APEX/APEXlang and Database skills available in your Codex environment.

Keep the following boundary:

- Use this repository for the stable Playground runtime, the included database, and the canonical APEX GenDev application.
- Use the public APEX/APEXlang skill for new application generation, additional pages, and larger application design work.
- Use the public Database skill for advanced schema design, migrations, performance, security, and additional Oracle features.
- Keep new applications in their own source directory or repository. The canonical app is under `workdir/projects/apex-gendev-ecosystem/`.
- If the public skills are unavailable or changing during their redesign, use the official Oracle documentation as the fallback. The Playground installation remains independent.

## 📚 Documentation

- [🧑‍💻 How to Work with the Playground](docs/playground-quick-start.md) – service sign-ins, database connections, SQL, and APEXlang starter commands
- [🗄️ Demo database scripts](skills/apex-gen-dev-ecosystem/db/) – database initialization and ONNX setup
- [📱 APEX GenDev app setup](skills/apex-gen-dev-ecosystem/apex/) – APEXlang validation/import scripts and application guidance; the local app source is kept only in `workdir/projects/apex-gendev-ecosystem/`

This README covers installation and reset, the how-to covers daily use, and the
project skills define the required installation and verification workflow.

## 🔑 APEX administration

For instance administration, open <http://localhost:28181/ords/apex_admin>
(use the configured `HOST_PORT` if changed). Sign in to workspace `INTERNAL`
as `ADMIN`. The local non-production setup synchronizes its password to
`ChangeMe_VSCode_12345`. The installer already provisions workspace `GENDEV`;
ordinary application development uses the `GENDEV` account rather than `ADMIN`.

## 🗂️ Local-only directories

- `workdir/` – local uploads, extracted packages, temporary files, and persistent attempt logs under `workdir/logs/`

The installer creates the required local directories. Their contents stay out of Git.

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

Start with `SKILL.md` for the workflow and `env/` for the installer.

```text
.
├── docs/
├── images/
├── skills/
│   └── apex-gen-dev-ecosystem/
│       ├── agents/
│       ├── apex/
│       ├── db/
│       │   ├── init/        # Fresh database initialization
│       │   ├── seed/        # Business and knowledge examples
│       │   ├── ords/        # Protected retrieval endpoint
│       │   └── reference/   # Historical sample inputs
│       ├── env/
│       ├── tests/
│       └── vscode/
└── videos/
```

## 🔗 Source

The playground originated from [Sonja Meyer's Medium article about the Developer Playground](https://medium.com/@sonja.meyer/do-it-yourself-updated-developer-playground-for-oracle-23ai-apex-24-2-ords-68c872fe4362). The database grounding module follows the [Oracle AI Vector Search ONNX model guidance](https://docs.oracle.com/en/database/oracle/oracle-database/26/vecse/import-pretrained-models-onnx-format-vector-generation-database.html).
