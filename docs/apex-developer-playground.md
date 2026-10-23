# 🚀 APEX Developer Playground

![Podman](https://img.shields.io/badge/Podman-5.8%2B-892CA0?logo=podman&logoColor=white)
![Oracle AI Database 26ai Free](https://img.shields.io/badge/Oracle%20AI%20Database%2026ai%20Free-F80000?logo=oracle&logoColor=white)
![APEX](https://img.shields.io/badge/APEX-26.2-0096D6?logo=oracle&logoColor=white)
![ORDS](https://img.shields.io/badge/ORDS-latest-F80000?logo=oracle&logoColor=white)

A reproducible, containerized Oracle APEX playground for local development with Podman, Oracle AI Database 26ai Free, ORDS, and APEX 26.2.

![Container Development](../images/01-cover.png)

> 🧭 This article is classified as `apex-playground-runtime` in the ecosystem. It describes the local platform/runtime layer—not the future database domain documentation or the future APEX application.

> 📖 This GitHub adaptation is based on the article [“Do it yourself: updated Developer Playground for Oracle 26ai, APEX 26.1 & ORDS” by Sonja Meyer](https://medium.com/@sonja.meyer/do-it-yourself-updated-developer-playground-for-oracle-23ai-apex-24-2-ords-68c872fe4362). The source title and URL describe the original article. This repository uses the `latest` container image tags for Database Free and ORDS, with APEX `26.2`.

## ✨ What this repository provides

- 🐳 Three preconfigured services through `compose.yml`: the database, ORDS, and browser-based VS Code
- 🧩 Automatic APEX/ORDS bootstrapping through the ORDS container image
- 📦 Persistent named volumes for database data, ORDS configuration, and VS Code configuration/extensions
- 🖼️ Local article images in [`images/`](../images/)
- 🧠 A dedicated, version-controlled Codex skill in [`skills/apex-gen-dev-ecosystem/`](../skills/apex-gen-dev-ecosystem/)

## 🧱 Architecture

```mermaid
flowchart LR
    H[🧑‍💻 Host / Browser]
    O[🌐 ORDS :8181]
    C[🧑‍💻 Browser-based VS Code :8443]
    A[🧩 Pinned APEX 26.2 Distribution workdir/downloads/apex/apex-26.2]
    D[(🗄️ Oracle AI Database 26ai Free :1521)]
    V[(💾 Named Volumes)]

    H --> O
    H --> C
    A --> O
    O --> D
    C --> D
    D --> V
```

The complete APEX directory obtained from Oracle is mounted into the ORDS container at `/opt/oracle/apex`. This makes the installation and static resources such as JavaScript, CSS, fonts, and images available to ORDS.

## 📌 Version matrix

| Component | Version / value |
|---|---|
| Oracle AI Database Free | 26ai through `ghcr.io/gvenzl/oracle-free:latest` |
| ORDS | `container-registry.oracle.com/database/ords:latest` |
| Oracle APEX | `26.2` — download separately from Oracle |
| SQLcl / APEXlang tooling | `26.2+` |
| Podman | tested with `5.8.2` |
| Host port for ORDS | `8181` (configurable through `env.playground`) |
| code-server | `4.137.0-39` — browser-based VS Code-compatible editor |
| Host port for VS Code | `8443` on localhost (configurable through `env.playground`) |

Database Free uses `ghcr.io/gvenzl/oracle-free:latest` and ORDS uses `container-registry.oracle.com/database/ords:latest`. These defaults are set in `skills/apex-gen-dev-ecosystem/env/env.playground` and the Compose fallbacks. Record the actual image digests in the local installation log to identify the releases used by each installation.

## ✅ Prerequisites

- macOS, Linux, or Windows with [Podman Desktop](https://podman-desktop.io/) or a compatible Podman installation
- At least **4 GB of memory** for the Podman VM
- `podman-compose`, for example on macOS:

  ```bash
  brew install podman-compose
  ```

- Access to the required Oracle container registries
- The complete APEX installation package from [Oracle APEX Downloads](https://apex.oracle.com/en/learn/getting-started/)

> ⚠️ The Oracle containers and APEX distribution are subject to the applicable Oracle license terms. The APEX package is therefore not committed to this repository.

## 🖥️ macOS, Linux, and Windows

The original article was created on a MacBook. The Compose topology is shared across macOS, Linux, and Windows, while the APEX host path is configurable. Windows-specific runtime validation remains a follow-up task.

| Host | Active path in `APEX_HOST_DIR` |
|---|---|
| macOS / MacBook | `./workdir/downloads/apex/apex-26.2` |
| Linux | `./workdir/downloads/apex/apex-26.2` |
| Windows | `./workdir/downloads/apex/apex-26.2` |
| Windows + WSL2 | `./workdir/downloads/apex/apex-26.2` |


## ⚡ Quick start

### 1. Confirm the host platform and create the configuration

All project files, downloads, logs, generated exports, and bind-mount sources stay under this repository. The setup does not reuse APEX, SQLcl, model files, extensions, or customer directories installed elsewhere on the host. Podman/Docker provide the container runtime and keep their managed image and volume storage. The setup always mounts its pinned APEX 26.2 distribution from `workdir/downloads/apex/apex-26.2`, independent of any pre-existing `./apex` directory. Keep `APEX_HOST_DIR=./workdir/downloads/apex/apex-26.2` in the designated environment file.


### 2. Prepare the Oracle Container Registry

ORDS may require a login to the Oracle Container Registry. Complete the login and any license confirmation according to Oracle's requirements:

```bash
podman login container-registry.oracle.com
```

The installer resolves and pulls the current supported Database Free image through the local `../skills/apex-gen-dev-ecosystem/env/env.playground` configuration:

```bash
sh skills/apex-gen-dev-ecosystem/run-compose.sh pull oraclefree ords
```

### 3. Initialize the database

Download the public Oracle-augmented all-MiniLM-L12-v2 ONNX embedding model before starting a fresh database volume:

```bash
sh skills/apex-gen-dev-ecosystem/db/download-onnx-model.sh
```

The model is stored only in the ignored `workdir/downloads/onnx/` directory. No API key is required. The database can then be started independently before APEX. This follows the bootstrap sequence from the article:

```bash
sh skills/apex-gen-dev-ecosystem/run-compose.sh up -d oraclefree
sh skills/apex-gen-dev-ecosystem/run-compose.sh logs -f oraclefree  # optional: follow initialization
```

The first database start may take several minutes because the database files are initialized in the named volume.

During this first initialization, the scripts in [`skills/apex-gen-dev-ecosystem/db/init/`](../skills/apex-gen-dev-ecosystem/db/init/) create the small demo schema, load the ONNX model into Oracle, generate 384-dimensional embeddings for the sample knowledge chunks, build the vector-search index, and print validation output. No API key is needed for this local seed data.

### 4. Provide the complete APEX distribution

1. Download the complete APEX 26.2 archive from [Oracle APEX Downloads](https://www.oracle.com/tools/downloads/apex-downloads/) into this repository's ignored `workdir/downloads/apex/` directory. Keep the archive there; never download it to a system Downloads folder or another external location.
2. The installer calculates the archive's SHA-256, extracts it into a temporary staging directory under `workdir/downloads/apex/`, and verifies `apex/images/apex_version.txt`. It uses `workdir/downloads/apex/apex-26.2` when free or when it already contains the matching verified distribution. If that path is occupied by different content, the resolver selects a unique unused sibling path based on the archive hash. The occupied path is never renamed, replaced, or deleted.
3. ORDS always mounts `workdir/downloads/apex/apex-26.2`. Any pre-existing `./apex` directory is ignored and is not used for this environment. `APEX_VERSION=26.2` and `APEX_HOST_DIR=./workdir/downloads/apex/apex-26.2` are pinned in the designated environment file.

For example, these files and directories should exist:

```text
workdir/downloads/apex/apex-26.2/
├── apexins.sql
├── apxremov.sql
├── builder/
├── core/
└── images/
```

> ❌ Copying only `apex/images` is not sufficient for this workflow. ORDS requires the complete APEX distribution.

### 5. Start ORDS and complete the core runtime

```bash
sh skills/apex-gen-dev-ecosystem/run-compose.sh up -d ords
sh skills/apex-gen-dev-ecosystem/run-compose.sh ps
```

This command starts ORDS after the database has been initialized. Once the core health and endpoint checks pass, start VS Code to complete the development environment; create and import the application afterwards.

### 6. Verify the core runtime

After the database is healthy and ORDS has started successfully:

- 🌐 ORDS landing page: <http://localhost:8181/ords>
- 🛠️ APEX Administration Services: <http://localhost:8181/ords/apex_admin>

First sign in to the `INTERNAL` workspace with the `ADMIN` account created during APEX initialization. In this local non-production playground, setup synchronizes its password to `ChangeMe_VSCode_12345`. Then create your own workspace, for example `DEV`, `APEX_TEST`, or `HR`.

Start VS Code after the database, ORDS, and APEX checks pass. Application creation and import are a later phase.

### 7. Optional: publish the ORDS retrieval endpoint

After ORDS is healthy, apply the separately maintained ORDS metadata script. This is intentionally not part of the database initialization mount because the ORDS package and metadata are available only after ORDS setup:

```bash
sh skills/apex-gen-dev-ecosystem/run-compose.sh exec -T oraclefree sqlplus / as sysdba \
  < skills/apex-gen-dev-ecosystem/db/ords/01_ords_rag_api.sql
```

The authenticated endpoint is exposed at `/ords/gendev/v1/knowledge/search/`. It accepts a text query and generates its embedding inside Oracle:

```text
/ords/gendev/v1/knowledge/search/?q=vector%20search%20for%20APEX
```

This endpoint performs retrieval only. A future APEX application or AI module can use the returned context without placing an API key in the database seed scripts.

### 8. Complete the environment: Start browser-based VS Code

After the core runtime is healthy, use the non-production shared password `ChangeMe_VSCode_12345` (configured in `../skills/apex-gen-dev-ecosystem/env/env.playground` for every login), download the latest public Oracle SQL Developer for VS Code `.vsix`, and start the editor:

```bash
sh skills/apex-gen-dev-ecosystem/vscode/update-sql-developer-vsix.sh
sh skills/apex-gen-dev-ecosystem/run-compose.sh up -d vscode
```

Open <http://127.0.0.1:8443>. VS Code opens the dedicated scratch workspace in `workdir/projects/` at `/home/coder/project`; the repository root and `.git` directory are not mounted. The workspace is shared by users of this VS Code instance. The Playground how-to is copied into this directory for in-editor access. The Oracle SQL Developer extension is installed from the local `workdir/downloads/vscode/` directory. The module-specific operational files are kept in the [`vscode/` resource directory](../skills/apex-gen-dev-ecosystem/vscode/); the user-facing quick start remains in the root [`README.md`](../README.md).

## 🛠️ CLI commands from the article

| Command | Purpose |
|---|---|
| `sh skills/apex-gen-dev-ecosystem/run-compose.sh config` | Validate the Compose file |
| `sh skills/apex-gen-dev-ecosystem/run-compose.sh up -d oraclefree` | Start only `oraclefree` |
| `sh skills/apex-gen-dev-ecosystem/run-compose.sh up -d ords` | Start only `ords` |
| `sh skills/apex-gen-dev-ecosystem/run-compose.sh up -d` | Start all services only after the core runtime is verified and VS Code prerequisites are ready |
| `sh skills/apex-gen-dev-ecosystem/run-compose.sh ps` | Show container status |
| `sh skills/apex-gen-dev-ecosystem/run-compose.sh logs -f oraclefree` | Follow database logs |
| `sh skills/apex-gen-dev-ecosystem/run-compose.sh logs -f ords` | Follow ORDS logs |
| `sh skills/apex-gen-dev-ecosystem/run-compose.sh stop` | Stop containers and keep data |
| `sh skills/apex-gen-dev-ecosystem/run-compose.sh start` | Start stopped containers |
| `sh skills/apex-gen-dev-ecosystem/run-compose.sh restart` | Restart containers |
| `sh skills/apex-gen-dev-ecosystem/run-compose.sh down` | Remove containers and network while keeping named volumes |
| `sh skills/apex-gen-dev-ecosystem/run-compose.sh exec oraclefree bash` | Open a shell in the database container |

The direct equivalents include:

```bash
sh skills/apex-gen-dev-ecosystem/run-compose.sh ps
sh skills/apex-gen-dev-ecosystem/run-compose.sh stop
sh skills/apex-gen-dev-ecosystem/run-compose.sh start
sh skills/apex-gen-dev-ecosystem/run-compose.sh down
```

## 🔐 Database connection

Inside the Compose network, ORDS uses:

```text
Host:    oraclefree
Port:    1521
Service: FREEPDB1
```

From the host, you can open a SQL*Plus session in the container:

```bash
sh skills/apex-gen-dev-ecosystem/run-compose.sh exec oraclefree bash
```

Or connect directly:

```bash
sh skills/apex-gen-dev-ecosystem/run-compose.sh exec -T oraclefree sqlplus / as sysdba
```

The exact container name may vary by Compose provider; `sh skills/apex-gen-dev-ecosystem/run-compose.sh ps` shows this project's containers.

## 💾 Data persistence and reset

The data is stored in named volumes and survives `run-compose.sh stop`, `run-compose.sh start`, `run-compose.sh restart`, and `run-compose.sh down`:

```text
ora_db_vol26ai  → database files
ords_config     → ORDS configuration
```

A complete reset deletes data. Run it only when you intentionally want to start over:

```bash
sh skills/apex-gen-dev-ecosystem/run-compose.sh down -v
```

> ⚠️ `down -v` is destructive: the database volume is removed and its local data is no longer available afterward.

## 🖼️ Images

The visuals sourced from the article are stored locally in [`images/`](../images/) and used at the relevant points in this document:

<details>
<summary>Show additional article images</summary>

![Podman Upgrade](../images/02-podman-upgrade.png)
![Oracle Asset](../images/03-oracle-asset.png)
![Database Container](../images/04-database-container.png)
![APEX Download](../images/05-apex-download.png)
![ORDS Startup Logs](../images/06-ords-startup-logs.png)
![ORDS Landing Page](../images/07-ords-landing.png)
![APEX Workspace](../images/08-apex-workspace.png)
![Podman Containers](../images/09-podman-containers.png)
![Final Podman Container Overview](../images/10-podman-containers-final.png)

</details>

Image sources and file mappings are documented in [`images/README.md`](../images/README.md). Follow the copyright and licensing notices of the original article.

## 🧭 Troubleshooting

### ORDS starts too early

The Compose file waits for the `oraclefree` healthcheck. Check the database first:

```bash
sh skills/apex-gen-dev-ecosystem/run-compose.sh ps
sh skills/apex-gen-dev-ecosystem/run-compose.sh logs -f oraclefree
```

### APEX files are missing

```bash
test -f workdir/downloads/apex/apex-26.2/apexins.sql
test -d workdir/downloads/apex/apex-26.2/images
```

If `workdir/downloads/apex/apex-26.2/apexins.sql` is missing, the pinned archive may not have been extracted there. Run the setup resolver; if the configured path is occupied, it selects an unused sibling path and leaves the existing content untouched. The setup never falls back to or changes an existing `./apex` tree.

### Port 8181 or 1521 is already in use

Change `HOST_PORT` in `../skills/apex-gen-dev-ecosystem/env/env.playground` for ORDS. If the host already has a listener on `1521`, adjust the database port mapping in `compose.yml`.

### The ORDS image cannot be pulled

Check the Oracle Container Registry login and repository permissions:

```bash
podman login container-registry.oracle.com
sh skills/apex-gen-dev-ecosystem/run-compose.sh pull ords
```

### Old database data prevents clean reinitialization

The database password variables alone only affect the first initialization of the database volume. The playground provisioning step synchronizes the SYS and GENDEV database passwords; changing an env value by itself does not update an existing database. To create a new local playground, remove the volume deliberately:

```bash
sh skills/apex-gen-dev-ecosystem/run-compose.sh down -v
```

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

## 🔗 Further sources

- [📖 Original article by Sonja Meyer](https://medium.com/@sonja.meyer/do-it-yourself-updated-developer-playground-for-oracle-23ai-apex-24-2-ords-68c872fe4362)
- [🧩 Oracle APEX Downloads](https://apex.oracle.com/en/learn/getting-started/)
- [🌐 Oracle REST Data Services](https://www.oracle.com/database/technologies/appdev/rest.html)
- [🧠 Oracle AI Vector Search: ONNX model import](https://docs.oracle.com/en/database/oracle/oracle-database/26/vecse/import-pretrained-models-onnx-format-vector-generation-database.html)
- [📦 Oracle Container Registry](https://container-registry.oracle.com/)
- [🧰 Oracle SQL Developer for VS Code downloads](https://www.oracle.com/database/sqldeveloper/vscode/download/)
- [🐳 gvenzl/oci-oracle-free](https://github.com/gvenzl/oci-oracle-free)
- [🦭 Podman Desktop](https://podman-desktop.io/)
- [🛠️ podman-compose](https://docs.podman.io/en/stable/markdown/podman-compose.1.html)

## 📄 Attribution

The technical implementation in this repository is an independent GitHub adaptation of the linked article. Article images are mirrored with source attribution only; the APEX software itself is not redistributed. Executable automation will be added modularly for each documentation module.
