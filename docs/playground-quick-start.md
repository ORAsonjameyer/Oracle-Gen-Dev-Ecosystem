# APEX Gen Dev Playground: Quick Start

**Using the local AI assistant? Open Cline in VS Code and check that the local
Qwen model is selected. Review proposed actions and edits.**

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

For APEXlang actions in the editor, click **No connection attached** in the
status bar and select **GENDEV Playground**. This attaches the saved connection
to the open application; creating the connection does not attach it automatically.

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

Try these two read-only queries to list the documents and preview their
searchable passages:

```sql
SELECT id, document_title, filename
FROM documentation_tab
ORDER BY id;

SELECT chunk_id, document_title, SUBSTR(chunk_data, 1, 200) AS preview
FROM knowledge_search
ORDER BY document_title, chunk_id
FETCH FIRST 10 ROWS ONLY;
```

For SQL Developer running directly on the host, use user `GENDEV`, host `127.0.0.1`, port `21521`, service `FREEPDB1`, and password `ChangeMe_VSCode_12345`.

## Use Vector Search

Open **Vector Search** in the APEX app, enter a phrase, and press Enter. The search uses the `Vector-Search` configuration and returns up to 10 results from `KNOWLEDGE_SEARCH`.

## Try a local AI coding assistant

Select the **Cline** icon in the VS Code activity bar to open its own chat;
the built-in **Chat** panel is separate. Open Cline's settings. A new playground supplies an
OpenAI-compatible provider with base URL `http://llama:8080/v1` and model ID
`Qwen/Qwen3-8B-GGUF:Q4_K_M`. The local endpoint does not require
an API key; `local` is a non-secret placeholder required by Cline. If the
provider is not selected, select it in Cline. Existing
Cline settings are preserved. Cline configuration is separate from the APEX
AI service. Then try:

```text
Read apex-gendev-ecosystem/application.apx and propose changing the application
name to APEX GenDev - Your Ecosystem. Do not change any other content.
```

Local Qwen's reliability for editing and tool use with Cline has not yet
been verified in this playground. Review proposed changes and validate the
application before importing it. Editing the APEXlang source alone does not
change the installed app. Existing Continue installations and settings are
preserved. The installer does not yet configure an external provider or skip
the local model service.

For application properties and new blank pages, `apexlang-references/` contains
a small selection of official Oracle references matching APEX 26.2. Each
snapshot records its source revision and checksums in `manifest.json`. Cline
can read the relevant app or page reference on demand. This is not the full
Oracle skill; other component types may need additional references.
The focused skill is installed at `.cline/skills/apexlang-basics/SKILL.md` in
the project workspace. Start a new Cline task after setup. If the skill does
not appear in Cline's slash-command menu, ask Cline to read that file before
working on the application. Check the tool activity to confirm that it read the
skill and relevant reference. The presence of the file or the model's
description of its capabilities does not by itself confirm that it was used.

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
SQL> apex import -files pages/p00006-vector-search.apx shared-components/lists/navigation-menu.apx shared-components/breadcrumbs/breadcrumb.apx
```

In this example, the Page 6 file is imported together with the navigation and
breadcrumb components it uses. In the APEX GenDev Playground repository, use
the gated project wrapper for the same file-level import:

```bash
sh skills/apex-gen-dev-ecosystem/apex/apex_import_application.sh --files \
  pages/p00006-vector-search.apx \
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

The `llama` service is part of the main Compose setup. In Podman Desktop,
open the playground's Compose group to start or stop the existing containers
or view the `llama` logs.

The service is for lightweight local experiments. The database's ONNX embeddings and Vector Search work without an external AI API key. To configure another provider, use APEX **Workspace Utilities → Generative AI Services** and enter credentials only in APEX.

## Tips

- If paste does not work in the VS Code terminal, allow **Clipboard** for the playground's VS Code site in your browser permissions, then reload the page.
- If `bash` says `apex: command not found`, run the direct `sql GENDEV/...` command above, then enter the APEX command at `SQL>`.
- To run a workspace SQL script from SQLcl, use its full path, for example `@/home/coder/project/my_script.sql`.
- To connect directly from this container as `GENDEV`, run `sql GENDEV/ChangeMe_VSCode_12345@//host.containers.internal:21521/FREEPDB1`. This playground publishes database port `21521`; replace it if the other Compose project uses a different host port.
- For a direct SYSDBA connection, run `sql sys/ChangeMe_VSCode_12345@//host.containers.internal:21521/FREEPDB1 as sysdba`. This command puts the password in shell history.

## Use ORDS RAG

Open **ORDS RAG** in the app and ask a question about the sample documents.
For example: *What information should be traceable in a knowledge base?*
The page shows the local AI answer, the source titles, and how closely each
retrieved passage matched the question.

The installer configures the protected ORDS retrieval endpoint and the
`ORDS_RAG` Web Credential. If retrieval fails, check the installer output for
`ORDS_RAG_RETRIEVAL_VERIFIED` and confirm the local model service is ready.
