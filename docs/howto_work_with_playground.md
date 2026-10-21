# How to Work with the APEX Gen Dev Playground

This guide covers the local browser links, database connections, useful SQL, and a starter workflow for APEXlang.

## Open the services

Use these links in a browser on the computer running Podman:

| Service | Link | Sign-in |
|---|---|---|
| VS Code | <http://localhost:28443> | `ChangeMe_VSCode_12345` |
| ORDS home | <http://localhost:28181/ords/> | Sign-in depends on the ORDS resource being opened |

The VS Code port is bound to the host's loopback address. `localhost` therefore works on the host computer; it is not a remote-access URL. This is a non-production playground and uses `ChangeMe_VSCode_12345` for every login. Never use this password in production.

## Sign-in and connection details

Use these accounts for the local playground:

<!-- PLAYGROUND_LOGIN_DETAILS_START -->

| Service | User / workspace | Connection details | Password |
|---|---|---|---|
| VS Code | `coder` | <http://localhost:28443> | `ChangeMe_VSCode_12345` |
| APEX GenDev workspace and app | `GENDEV` in workspace `GENDEV` | Builder: <http://localhost:28181/ords/f?p=4550:1>; app: <http://localhost:28181/ords/r/gendev/apex-gendev-ecosystem/home> | `ChangeMe_VSCode_12345` |
| Oracle SQL Developer | `GENDEV` | `oraclefree:1521/FREEPDB1` inside VS Code; `127.0.0.1:21521/FREEPDB1` from the host | `ChangeMe_VSCode_12345`; VS Code saves it in its protected DBTools store |
| Oracle Database administrator | `SYS AS SYSDBA` | `oraclefree:1521/FREEPDB1` inside VS Code; `127.0.0.1:21521/FREEPDB1` from the host | `ChangeMe_VSCode_12345` |

This non-production playground uses `ChangeMe_VSCode_12345` for every listed login. The value is intentionally shared and documented for this local environment; never use or reuse it in production.

The APEX workspace login is `GENDEV`, matching the database username. APEX and database credentials are separate account records even though they use the same username and shared playground password.

The Playground app belongs in the `GENDEV` APEX workspace, mapped to the `GENDEV` parsing schema. Setup creates that workspace and mapping if they are missing. Import the app while connected as the database user `GENDEV`; use workspace `GENDEV` and parsing schema `GENDEV` for the import.
<!-- PLAYGROUND_LOGIN_DETAILS_END -->

## VS Code workspace

The editor opens `/home/coder/project`, which is the host directory `workdir/projects/`. This is a writable scratch workspace shared by users of this VS Code instance. It is separate from the Git repository, and the repository's source and `.git` directory are not mounted into the container. The workspace survives VS Code container recreation and is ignored by Git. This how-to is copied into the workspace during installation so it is available from the VS Code Explorer.

The whole `workdir/` directory is not mounted. The SQL Developer VSIX is mounted separately, read-only. The canonical APEXlang application is stored in `workdir/projects/apex-gendev-ecosystem/`, which is the only maintained app copy. Use other folders here for SQL scripts, notes, and temporary work. Do not put private data there: all users of this shared VS Code login can access its contents.

The canonical app source is available in the workspace at `/home/coder/project/apex-gendev-ecosystem` and read-only for the installer at `/opt/oracle/apex-source`. The rest of the repository, including `.git`, remains outside the container.

## Connect to the database

### SQL Developer extension

The Oracle SQL Developer extension is installed and enabled at VS Code startup. In its Connections view, open **GENDEV Playground** and connect. It targets the application schema with a password saved in the protected DBTools store in the `vscode_dbtools` volume.

The connection uses these values from inside the Compose network:

| Setting | Value |
|---|---|
| User | `GENDEV` |
| Host | `oraclefree` |
| Port | `1521` |
| Service name | `FREEPDB1` |

For a SQL Developer client running directly on the host, use host `127.0.0.1`, port `21521`, and service `FREEPDB1`. Use `ChangeMe_VSCode_12345` as the password. The host and container endpoints are different because `oraclefree` is the Compose network name.

### SQLcl from the VS Code terminal

The SQL Developer extension bundles SQLcl, and the container adds its `sql` command to the terminal `PATH`. Connect with a password prompt; do not put the password in the command or shell history:

```text
sql /nolog
SQL> connect GENDEV@//oraclefree:1521/FREEPDB1
Enter password: ChangeMe_VSCode_12345
```

To run a SQL script stored in the workspace, use its container path:

```sql
@/home/coder/project/sql/my_report.sql
```

## Useful SQL

The first database initialization creates the `GENDEV` demo schema, sample departments, customers, products, orders, and knowledge-search tables. Try these read-only queries in a SQL Developer worksheet or SQLcl:

```sql
SELECT USER AS connected_user,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS database_service
FROM dual;

SELECT department_code, department_name
FROM gd_departments
ORDER BY department_code;

SELECT order_number, order_date, order_status, customer_name, item_count
FROM gd_order_summary_v
ORDER BY order_date;

SELECT document_title,
       section_title,
       chunk_no,
       SUBSTR(chunk_text, 1, 200) AS preview
FROM gd_knowledge_search_v
ORDER BY document_title, chunk_no
FETCH FIRST 10 ROWS ONLY;
```

You can also inspect the schema from the worksheet:

```sql
SELECT table_name
FROM user_tables
ORDER BY table_name;

DESC gd_customers
```

The playground includes an ONNX model and a vector index for local semantic search. The optional authenticated ORDS retrieval module is configured separately; its URL is `/ords/gendev/v1/knowledge/search/?query=...` only after `skills/apex-gen-dev-ecosystem/db/ords/01_ords_rag_api.sql` has been applied. The database model does not need an external GenAI API key.

### Local AI service for lightweight experiments

The standard playground setup starts the local AI service from the main `compose.yml` before creating or importing the APEX app. It uses the official `llama.cpp` server image from GHCR and IBM's Granite 4.1 3B GGUF model from IBM's Hugging Face repository. This model family is generally approvable under Oracle's internal policy, subject to the full policy and any applicable approval requirements. From the repository root, start or recover the service independently with:

```bash
podman-compose --env-file skills/apex-gen-dev-ecosystem/env/env.playground -f compose.yml up -d llama
podman-compose --env-file skills/apex-gen-dev-ecosystem/env/env.playground -f compose.yml logs --follow llama
```

The equivalent Docker command is `docker compose --env-file skills/apex-gen-dev-ecosystem/env/env.playground -f compose.yml up -d llama`. The `llama` service downloads the model into the Compose-managed `granite_model_cache` volume. It has no host-directory mount and no published host port. It is reachable by the database on a dedicated Compose network; VS Code is not attached to that network. The initial image pull requires GHCR access; the model pull requires access to IBM's Hugging Face repository. Any manually staged archives belong under `workdir/downloads/ollama/`, which is never mounted into a running container.

The playground's current APEX configuration already has a workspace-level service named **Local Granite Playground** (Static ID `LOCAL_GRANITE`) and selects it in Application 100 under **Application Attributes → AI → Service**. Its provider is **Generic (OpenAI API Compatible)**, Provider API is **Responses**, Endpoint URL is `http://llama:8080/v1`, and AI Model is `ibm-granite/granite-4.1-3b-GGUF:Q4_K_M`. No API credential is needed. The connection test succeeded. The APEX service object is workspace-level and therefore visible to apps in workspace `GENDEV`; the application attribute selects it for this app.

If the service needs to be recreated, use **App Builder → Workspace Utilities → Generative AI → Create**, enter the values above, turn **Default for New Apps** off, and use **Test Connection** before saving. Then select the service in the app under **Application Attributes → AI → Service**. The server supports the OpenAI-compatible Responses API. Setup does not ask the user to choose a provider.

For more substantial AI work, configure an approved provider in Workspace Utilities, then select that service for the application. Provider credentials belong in APEX's credential form, not in this shared project folder. The demo's ONNX/vector search does not require an AI provider. See [Oracle's APEX 26.2 setup guide](https://docs.oracle.com/en/database/oracle/apex/26.2/apxdc/configuring-generative-ai-service.html), [llama.cpp's official container guide](https://github.com/ggml-org/llama.cpp/blob/master/docs/docker.md), and [IBM's Granite 4.1 GGUF model](https://huggingface.co/ibm-granite/granite-4.1-3b-GGUF).

## Start an APEXlang project

APEXlang files are text source files, usually organized as an application directory with `.apex/`, `application.apx`, `deployments/`, `pages/`, and `shared-components/`. Create a new directory in the workspace so `apex generate` does not overwrite existing files:

```bash
mkdir -p /home/coder/project/hello-playground
cd /home/coder/project/hello-playground
sql /nolog
```

At the SQLcl prompt, generate starter files and validate them without importing:

```text
SQL> apex generate -name "Hello Playground" -dir .
SQL> apex validate -input .
SQL> exit
```

Validation compiles the APEXlang source and reports syntax or compilation errors. It does not create or update an application in the database.

### Import or export an application

Import requires a connection to the target parsing schema and the correct APEX workspace mapping. First validate the source and confirm the target application ID is available. `apex import` can create or update an application, so use it only when the target is clear:

```text
sql /nolog
SQL> connect GENDEV@//oraclefree:1521/FREEPDB1
Enter password: ChangeMe_VSCode_12345
SQL> apex import -input /home/coder/project/hello-playground
```

To export an existing application, connect as its parsing schema and choose a new, empty output directory:

```text
SQL> apex export -applicationid <application-id> -exptype APEXLANG -dir /home/coder/project/exported-app
```

Do not use an existing directory for export unless you intend to replace its files. See the [SQLcl APEXlang command guide](https://docs.oracle.com/en/database/oracle/sql-developer-command-line/26.1/sqcug/apexlang.html) for `generate`, `validate`, `import`, and `export` options. The APEXlang compiler version can be selected by `.apex/apexlang.json`.

## Host-side service checks

Run Compose commands from the repository checkout on the host, not from `/home/coder/project`:

```bash
podman-compose --env-file skills/apex-gen-dev-ecosystem/env/env.playground -f compose.yml ps
podman-compose --env-file skills/apex-gen-dev-ecosystem/env/env.playground -f compose.yml logs --tail=100 oraclefree
```

The canonical APEX GenDev application is created or imported only after Database/ORDS/APEX, VS Code, and llama.cpp are ready, the local APEX Generative AI service connection test succeeds, and the GENDEV workspace/schema is available. Setup assigns that service in the app's AI attributes and verifies it before reporting completion. For installation, reset, and sample-data details, see the [playground setup guide](apex-developer-playground.md) and the [repository README](../README.md).
