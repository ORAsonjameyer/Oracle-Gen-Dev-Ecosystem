# 🚀 APEX Gen Dev Ecosystem

Modular GitHub documentation and executable building blocks for a local Oracle APEX Gen Dev ecosystem.

<a href="videos/gendevrealms.mp4">
  <img src="images/gendevrealms-modern.png" alt="The modern APEX GenDev Ecosystem" width="80%">
</a>

## 🧭 Choose how to start

Plan for **at least 20 GB of free disk space** for a fresh local installation. Actual usage
varies with container image versions, cached downloads, and the data you add.
If Podman or Docker runs in a VM, also check its available disk space for the
container images, database files, and local Qwen model.

Choose an installation path below. The commands in backticks are prompts for
your local AI agent.

| Option | When to use it |
| --- | --- |
| `Please install APEX Gen Dev` | Use this when you already have a copy of this repository on your computer. Open the repository folder in your AI agent and make sure Podman or Docker is running. The installer sets up Oracle Database, APEX, browser-based VS Code, and the local AI model. The demo app comes with sample documents so you can try search and ask questions right away. [Installation instructions](skills/apex-gen-dev-ecosystem/SKILL.md#when-asked-to-install).<br><br>**Example prompt**<br>*Please install APEX Gen Dev.<br>Use the project in this workspace and follow its setup instructions. Show progress in this chat until setup succeeds or fails. When the playground is ready, show me how to open the APEX app, APEX Builder, and VS Code.* |
| `Please install APEX Gen Dev without Cloning` | Install into a new folder under `/tmp/GenDev/`. A private repository requires authenticated read access. [No-clone instructions](skills/apex-gen-dev-ecosystem/references/install-and-operate.md#install-without-cloning).<br><br>**Example prompt**<br>*Please install APEX Gen Dev without Cloning.<br>Follow the setup instructions on the `main` branch of `https://github.com/ORAsonjameyer/Oracle-Gen-Dev-Ecosystem`. Fetch only the required files in the background without opening a browser. Do not use `git clone` or `gh repo clone`, even in a temporary folder. Show progress in this chat until setup succeeds or fails.* |
| **GitHub Codespaces (pilot)** | **Automatic no-clone setup.** GitHub checks out the four starter files. After you confirm **Create codespace**, the starter downloads the required GenDev files individually, skips the video, and cleans up temporary files after setup. The starter requests at least **8 GB RAM and 64 GB disk**; the Qwen setup on this configuration still needs a fresh test.<br><br>[![Open in GitHub Codespaces](https://github.com/codespaces/badge.svg)](https://codespaces.new/ORAsonjameyer/gendev-codespace-starter)<br><br>A GitHub account is required. Depending on the available free compute and storage quota, usage may be free; beyond the quota, a payment method and spending limit may be needed. Check who pays and the machine type on the creation screen. Storage can be charged while the Codespace is stopped. [Codespaces billing](https://docs.github.com/en/billing/concepts/product-billing/github-codespaces). |
| `Please reset APEX Gen Dev` | Reset an existing playground. For a no-clone setup, use the setup session or pass the installation folder shown after setup. In a new session, also provide the repository URL so the agent can read the reset instructions. The reset removes the project's database and model volumes after you answer the cleanup questions. [Reset instructions](skills/apex-gen-dev-ecosystem/references/install-and-operate.md#reset). |

For installation without cloning, give your agent the
[GitHub repository URL](https://github.com/ORAsonjameyer/Oracle-Gen-Dev-Ecosystem).
The agent creates a fresh folder such as `/tmp/GenDev/playground.A1b2C3`.
It reads the skill instructions from GitHub and saves the runtime files
locally. The local container runtime must be able to mount that folder.
The password for starting the env is: `ChangeMe_VSCode_12345`

## 📦 What you get

A local Oracle APEX app with sample documents ready to search. You can find
passages by meaning, ask the AI assistant questions about those documents, or
upload your own PDFs. VS Code and SQLcl are included for when you want to
explore or change the app yourself.

## 👣 Your first 5 minutes

To set up the playground, send `Please install APEX Gen Dev` to your agent.
Once setup is ready, use the app link from the installer:

1. Open **Vector Search**, enter `data ownership`, and press **Enter**. The
   results show passages related to your search.
2. Open **RAG Search**, select **Start chatting**, and ask: *What information
   should be traceable in a knowledge base?*

Both demos use the sample documents. You can try them without uploading a file.

### 💬 Optional setup feedback

After trying any setup path, you can share your choice and whether the demo
opened via the [playground feedback form](https://github.com/ORAsonjameyer/Oracle-Gen-Dev-Ecosystem/issues/new?template=playground-feedback.yml).
Submitting the form creates a GitHub issue visible to anyone with access to
the repository's issues. The installer sends no feedback automatically.

To review responses, search Issues for `is:issue "Playground setup feedback" in:title`
and count the results by setup path and outcome. These counts cover voluntary
responses.

## 🛠️ What the installer does

Both installation paths use the same installer. They require `python3` on the
host and a working Podman or Docker environment with Compose. The playground
supplies browser-based VS Code and its bundled SQLcl.

The installer starts and verifies each service in order: Oracle Database,
ORDS with APEX 26.2, VS Code with bundled SQLcl, then local Qwen. Once
all four are ready, it prepares the workspace, builds the application data
model and installs App 100. When the automated checks pass, it prints **Ready for
local use** and separate links for the APEX app, APEX Builder, and VS Code.
Full acceptance, including browser
checks, and the official export are separate. The redacted installation log
is under `workdir/logs/`.

The setup and maintenance scripts live under [`skills/apex-gen-dev-ecosystem/`](skills/apex-gen-dev-ecosystem/).

| Directory | Responsibility | Entry point or contract |
| --- | --- | --- |
| `env/` | Install and reset the complete environment | `env_install_playground.sh`, `env_reset_playground.sh` |
| `apex/` | Generate, validate, import and export the application | `apex_import_application.sh`, `apex_application_spec.md` |
| `db/` | ONNX download and verification, sample data and ORDS | `db_download_onnx_model.sh` |
| `vscode/` | Download and inspect SQL Developer and its bundled SQLcl | `vscode_download_sql_developer_vsix.sh` |

Maintainers can keep development tests in the Git-ignored
`workdir/development-tests/` directory. Those tests are not distributed with
the playground and are not needed to install or use it. The installer still
runs its own readiness checks.

### 🧩 How the playground is built

The [project skill](skills/apex-gen-dev-ecosystem/SKILL.md) describes the
workflow. The same repository commands are used by people, agents, and CI.

| Use | In this project |
| --- | --- |
| **Markdown** | Installation workflow, troubleshooting, the app specification, and concrete [manual acceptance checks](skills/apex-gen-dev-ecosystem/apex/SKILL.md#manual-acceptance). |
| **Shell, Compose, and SQLcl** | Start services, wait for readiness, and validate, import, and export APEXlang. |
| **SQL and PL/SQL** | Check the model, vector index, sample data, and installed APEX settings. Run database checks for PDF processing and RAG. |
| **Python where useful** | Generate APEXlang from the SQLcl starter, prepare sample data and fixtures, and inspect native HTTP responses. |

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
| Oracle AI Database Free | `ghcr.io/gvenzl/oracle-free:latest`, pulled during setup |
| Oracle APEX | Public APEX 26.2 full distribution, matched to the App 100 APEXlang specification |
| Oracle REST Data Services | `container-registry.oracle.com/database/ords:latest`, pulled during setup |
| Browser-based VS Code | [Coder code-server](https://github.com/coder/code-server/pkgs/container/code-server), image `ghcr.io/coder/code-server:latest` pulled during setup |
| SQL Developer for VS Code and SQLcl | Latest public Oracle Linux VSIX for the playground architecture, including its bundled SQLcl |

The installer checks [Oracle's VSIX download page](https://www.oracle.com/database/sqldeveloper/vscode/download/)
on each run and reuses a cached package if its SHA-256 matches Oracle's.

APEX uses the English full distribution from
[Oracle APEX Downloads](https://www.oracle.com/tools/downloads/apex-downloads/).
Upgrading APEX to a new release requires updating the app specification and
validating a fresh APEXlang build. Oracle distributes APEX patch bundles
separately through My Oracle Support.

If a download stalls or fails on a corporate network, check the failing host
and error first. [VPN and proxy troubleshooting](skills/apex-gen-dev-ecosystem/references/install-and-operate.md#vpn-and-proxy-troubleshooting).

## 🧑‍💻 Browser-based VS Code

The installer starts [code-server](https://github.com/coder/code-server) and
sets up Oracle SQL Developer for VS Code. Once setup succeeds, open
<http://127.0.0.1:28443/?folder=/home/coder/project> or use the workspace URL
printed by the installer. The **GENDEV Playground** connection and bundled `sql` command are
available in the editor. See the [Playground Quick Start](docs/playground-quick-start.md)
for sign-in details and example commands.

VS Code and the other Compose services share the same
[`env.playground`](env.playground) configuration beside `compose.yml`.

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

Git ignores all of `workdir/`, including downloads, logs, user documents,
generated source, and exports. A fresh build restores the repository's sample
data.
The staged source check can compile a new candidate without replacing the
working app. A full fresh installation through import and export, plus the
visual checks, is a separate acceptance run.

The local Qwen3 8B model is part of the standard environment setup. The official `llama.cpp` server image runs from GHCR and downloads the GGUF model from Hugging Face into a Compose-managed volume. Check the applicable model-use rules for your organization. To start or recover that service independently:

```bash
sh skills/apex-gen-dev-ecosystem/env/env_run_compose.sh up -d llama
sh skills/apex-gen-dev-ecosystem/env/env_run_compose.sh logs --follow llama
```

The model and its cache stay inside Compose. The database reaches Qwen on
the private AI network. GenDev VS Code reaches Qwen on a separate internal
network. The model has no published host port. The APEX workspace service
`LOCAL_QWEN` uses Qwen through the
Responses API at `http://llama:8080/v1`. For details, see
[Oracle's APEX 26.2 configuration guide](https://docs.oracle.com/en/database/oracle/apex/26.2/apxdc/configuring-generative-ai-service.html)
and the [official llama.cpp container documentation](https://github.com/ggml-org/llama.cpp/blob/master/docs/docker.md).

The local `.apx` files in `workdir/projects/apex-gendev-ecosystem/` are the working app source. After editing App 100 in APEX Builder, follow the [application skill](skills/apex-gen-dev-ecosystem/apex/SKILL.md#capture-changes-from-apex-builder) to carry the changes into the specification and generator so a fresh checkout can reproduce them.

## 🛠️ Advanced: create additional applications

Use this repository's skill for the Playground runtime, its demo database,
and App 100, including new pages in that app. Its local source lives in
`workdir/projects/apex-gendev-ecosystem/`.

Once the playground is ready, you can explicitly choose the public Oracle
APEXlang or Database skills for a separate project. Keep those projects in
their own source directories or repositories.

## 📚 Documentation

- [🧑‍💻 How to Work with the Playground](docs/playground-quick-start.md) – service sign-ins, database connections, SQL, and APEXlang starter commands
- [🗄️ Demo database scripts](skills/apex-gen-dev-ecosystem/db/) – ONNX setup, demo data, and ORDS
- [📱 APEX GenDev app setup](skills/apex-gen-dev-ecosystem/apex/SKILL.md) – application guidance and links to the APEXlang scripts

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

For a no-clone installation, send `Please reset APEX Gen Dev` to your agent.
Use the same session as setup or include the installation folder and the
repository URL. The agent fetches the reset helpers when needed.
Choose **Reset and keep the installation folder** to reuse the folder later,
or **Delete the entire no-clone installation folder** to uninstall it.
Uninstall requires confirmation of the displayed path and removes everything
inside it, including your files, downloads, and logs.

From a repository checkout, run:

```bash
sh skills/apex-gen-dev-ecosystem/env/env_reset_playground.sh
```

The script shows the configured Compose project and asks three questions before removing anything:

1. `Delete old logs? [y/N]`
2. `Really delete the local generated APEX app? [y/N]`
3. `Delete downloads, including the APEX package? [y/N]`

Press Enter to keep that category. After all three answers, the reset removes only this project's containers, networks, and the volumes declared in the current Compose file, including the database and local model data, then performs the selected local cleanup. Older volumes not declared in the current Compose file are preserved. The app question applies only to `workdir/projects/apex-gendev-ecosystem/`; other projects, SQL exports, and the workspace guide are kept. The deployed database app is removed with the database volume regardless of the local-source choice. The new reset log is always kept. Repository source, configuration, legacy `apex/`, images, and unrelated containers and volumes, including `db2601free`, are preserved. Incomplete input cancels the reset before anything is removed. Installation does not run a reset automatically.

## 📁 Repository structure

Start with the [project skill](skills/apex-gen-dev-ecosystem/SKILL.md) for the
workflow and [installer](skills/apex-gen-dev-ecosystem/env/env_install_playground.sh).
After a no-clone setup, the local installation contains this `README.md`
with links adapted to the installation and a static cover image, `compose.yml`,
`env.playground`, the Compose-mounted files in `playground_env/`, and
`workdir/`. The agent fetches individual setup files into a separate
temporary folder and removes it when the attempt ends. Start or stop the existing containers
in Podman Desktop. In VS Code, users work under `workdir/projects/`.

```text
.
├── compose.yml
├── docs/
├── env.playground
├── images/
├── playground_env/
│   ├── db/init/    # Compose database initialization
│   └── vscode/     # Compose editor and SQLcl startup
├── skills/         # Instructions, App 100 specification, setup and maintenance
└── videos/
```

## 🔗 Source

The playground started with Sonja Meyer's article “Do it yourself: updated Developer Playground for Oracle 26ai, APEX 26.1 & ORDS,” listed in [Oracle Database Monthly News](https://blogs.oracle.com/coretec/oracle-database-monthly-news-september-2026-quick-links).

The numbered screenshots in `images/` come from that article and show earlier
versions of the setup. Rights remain with their respective owners.
`gendevrealms-cover.png` preserves the original story artwork, and
`gendevrealms-modern.png` is the current playground illustration.

The database grounding module follows the [Oracle AI Vector Search ONNX model guidance](https://docs.oracle.com/en/database/oracle/oracle-database/26/vecse/import-pretrained-models-onnx-format-vector-generation-database.html).
