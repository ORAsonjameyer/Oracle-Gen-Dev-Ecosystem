# APEX Gen Dev Playground — Quick Start

Use this page as a quick reference for the running playground. Installation and reset steps are in the [repository README](https://github.com/ORAsonjameyer/Oracle-Gen-Dev-Ecosystem#readme).

## Open the playground

<!-- PLAYGROUND_LOGIN_DETAILS_START -->

| Service | Link | Login user | Password |
|---|---|---|---|
| VS Code | <http://localhost:28443> | No username; password only | `ChangeMe_VSCode_12345` |
| APEX app | <http://localhost:28181/ords/r/gendev/apex-gendev-ecosystem/home> | `GENDEV` in workspace `GENDEV` | `ChangeMe_VSCode_12345` |
| APEX Builder | <http://localhost:28181/ords/f?p=4550:1> | `GENDEV` in workspace `GENDEV` | `ChangeMe_VSCode_12345` |

Use `GENDEV` for all APEX and database logins, including SQL Developer and SQLcl. VS Code asks only for the shared password and has no username field. The same non-production password is used for all playground logins. Do not use it in production. The VS Code workspace is `/home/coder/project`; its files are shared with users of this playground, so do not store private data there.

<!-- PLAYGROUND_LOGIN_DETAILS_END -->

## Work in VS Code

- Use the Explorer to create SQL scripts, APEXlang projects, notes, and other working files under `/home/coder/project`.
- The canonical app source is `/home/coder/project/apex-gendev-ecosystem`.
- Files in the project workspace remain available when the VS Code container is recreated.

## Connect to Oracle Database

In the VS Code **SQL Developer** panel, open **GENDEV Playground** and connect. The connection uses:

| Setting | Value |
|---|---|
| User | `GENDEV` |
| Host | `oraclefree` |
| Port | `1521` |
| Service | `FREEPDB1` |
| Password | `ChangeMe_VSCode_12345` |

From the VS Code terminal, connect directly as `GENDEV`:

```bash
sql GENDEV/ChangeMe_VSCode_12345@//oraclefree:1521/FREEPDB1
```

Try these queries:

```sql
SELECT department_code, department_name
FROM gd_departments
ORDER BY department_code;

SELECT order_number, order_date, order_status, customer_name, item_count
FROM gd_order_summary_v
ORDER BY order_date;

SELECT document_title, section_title, chunk_no,
       SUBSTR(chunk_text, 1, 200) AS preview
FROM gd_knowledge_search_v
ORDER BY document_title, chunk_no
FETCH FIRST 10 ROWS ONLY;
```

For SQL Developer running directly on the host, use user `GENDEV`, host `127.0.0.1`, port `21521`, service `FREEPDB1`, and password `ChangeMe_VSCode_12345`.

## Use Knowledge Search

Open **Knowledge Search** in the APEX app, enter a phrase, and press Enter. Each result shows its title, text, and vector distance. Smaller distances indicate closer vector matches. The current cutoff is `1`; a stricter value such as `0.8` can filter weaker matches when the APEXlang compiler accepts decimal values.

## Create and validate an APEXlang project

Create a new folder so starter files do not replace existing work. The final command connects directly to the database as `GENDEV`:

```bash
mkdir -p /home/coder/project/hello-playground
cd /home/coder/project/hello-playground
sql GENDEV/ChangeMe_VSCode_12345@//oraclefree:1521/FREEPDB1
```

At the resulting `SQL>` prompt, generate and validate the starter app:

```text
SQL> apex generate -name "Hello Playground" -dir . -workspace GENDEV
SQL> apex validate -input . -workspace GENDEV
```

Validate the included app source with:

```text
sql GENDEV/ChangeMe_VSCode_12345@//oraclefree:1521/FREEPDB1
SQL> apex validate -input /home/coder/project/apex-gendev-ecosystem/ -workspace GENDEV
```

To import an app, start SQLcl directly as `GENDEV` with the command below, then specify the workspace. Import can create or update the application at the ID in its source:

```text
sql GENDEV/ChangeMe_VSCode_12345@//oraclefree:1521/FREEPDB1
SQL> apex import -input /home/coder/project/hello-playground -workspace GENDEV
```

For an existing app on APEX 26.2, you can import selected APEXlang files during
development. Change into the application source directory first; file paths
are relative to that directory. Include shared component files when the page
depends on changes to navigation, breadcrumbs, or other shared components.
File-level import is a development workflow; use a full application import
for production deployment.

```text
sql GENDEV/ChangeMe_VSCode_12345@//oraclefree:1521/FREEPDB1
SQL> cd /home/coder/project/apex-gendev-ecosystem
SQL> apex validate -input . -workspace GENDEV
SQL> apex import -files pages/p00003-database-rag.apx shared-components/lists/navigation-menu.apx shared-components/breadcrumbs/breadcrumb.apx
```

In this example, the Page 3 file is imported together with the navigation and
breadcrumb components it uses. In the APEX GenDev Playground repository, use
the gated project wrapper for the same file-level import:

```bash
sh skills/apex-gen-dev-ecosystem/apex/apex_import_application.sh --files \
  pages/p00003-database-rag.apx \
  shared-components/lists/navigation-menu.apx \
  shared-components/breadcrumbs/breadcrumb.apx
```

Export an existing app to a new output folder:

```text
sql GENDEV/ChangeMe_VSCode_12345@//oraclefree:1521/FREEPDB1
SQL> apex export -applicationid 100 -exptype APEXLANG -dir /home/coder/project/exported-app
```

The `sql` command connects to the database directly. Enter `apex generate`, `apex validate`, `apex import`, and `apex export` at the resulting `SQL>` prompt. `sqlplus` is not installed in this environment.

## Use the local AI service

The `llama` service is part of the main Compose setup. From the repository root, start it or check its output with:

```bash
sh skills/apex-gen-dev-ecosystem/env/env_run_compose.sh up -d llama
sh skills/apex-gen-dev-ecosystem/env/env_run_compose.sh logs --follow llama
```

The service is for lightweight local experiments. The database's ONNX embeddings and Knowledge Search work without an external AI API key. To configure another provider, use APEX **Workspace Utilities → Generative AI Services** and enter credentials only in APEX.

## Tips

- If paste does not work in the VS Code terminal, allow **Clipboard** for `http://localhost:28443` in the browser's site permissions, then reload the page.
- If `bash` says `apex: command not found`, run the direct `sql GENDEV/...` command above, then enter the APEX command at `SQL>`.
- To run a workspace SQL script from SQLcl, use its full path, for example `@/home/coder/project/my_script.sql`.
- To connect directly from this container as `GENDEV`, run `sql GENDEV/ChangeMe_VSCode_12345@//host.containers.internal:21521/FREEPDB1`. This playground publishes database port `21521`; replace it if the other Compose project uses a different host port.
- For a direct SYSDBA connection, run `sql sys/ChangeMe_VSCode_12345@//host.containers.internal:21521/FREEPDB1 as sysdba`. This command puts the password in shell history.
