# APEX GenDev Ecosystem: rebuild specification

This tracked specification and the linked database SQL and image assets are the
inputs for rebuilding the application from scratch. No exported application or
pre-existing `workdir/projects/apex-gendev-ecosystem/` is required. Generate
an APEX 26.2 starter with SQLcl and author the components below in the single
Git-ignored canonical directory. Preserve a nonempty existing source tree and
existing database data; compare it against this specification before reuse.
The application uses APEXlang MMD `26.2.0+3479`. Validate with the playground's
bundled SQLcl, then use the prescribed importer and verification scripts. Do not
substitute different component or source types when authoring the application.

## Application shell and shared components

- Application ID **101**, name **APEX GenDev Ecosystem**, alias
  `APEX-GENDEV-ECOSYSTEM`, workspace and parsing schema `GENDEV`. The deployment
  JSON sets `workspace.name` to `GENDEV`, `app.id` to `101`, and
  `app.runtime.debugging` to `true`. Generate fresh session-protection secrets;
  do not copy a prior checksum salt or credentials.
- Use Oracle APEX Accounts, Universal Theme 42 based on `ut-26.2`, Iris style,
  Font APEX, global page 0, home page 1 and login page `LOGIN`. Use text logo
  `APEX GenDev Ecosystem`; hide Built with APEX footer. Date, timestamp and
  timestamp-with-time-zone format masks are `DS`; feedback is allowed.
- Side navigation uses `@/side-navigation-menu` with `#DEFAULT#`,
  `js-defaultCollapsed`, `js-navCollapsed--hidden`, `t-TreeNav--styleA`.
  Use the standard navigation bar template and list. Menu entries in order:
  Home (page 1, `fa-home`, sequence 10); Knowledge Sources (page 2, `fa-table`,
  20, current on pages 2 and 3); Vector Search (page 6, `fa-search`, 30);
  RAG Search (page 7, `fa-comments`, 40). The breadcrumb contains Home,
  Knowledge Sources, Vector Search and RAG Search pointing to those pages.
  Navigation bar shows `&APP_USER.` with `fa-user`, an authenticated-only
  separator, and authenticated-only Sign Out with `fa-sign-out` and
  `&LOGOUT_URL.`. Include static BOOLEAN LOV: Yes/TRUE (1), No/FALSE (2).
- Register application static image `images/gendevrealms-modern.png` from
  [`images/gendevrealms-modern.png`](../../../images/gendevrealms-modern.png),
  and `images/apex-gendev-ecosystem-logo.png` from
  [`images/apex-app/apex-gendev-ecosystem-logo.png`](../../../images/apex-app/apex-gendev-ecosystem-logo.png).
  Register the five `icons/app-icon-*.png` files from
  [`images/apex-app/icons/`](../../../images/apex-app/icons/). The 512-pixel
  icon appears on Home and Login. These are image assets, not an app export.
- Use workspace vector provider `LOCAL_ONNX_EMBEDDINGS`, database ONNX model
  `GENDEV.ALL_MINILM_L12_V2`. The existing workspace service `LOCAL_GRANITE`
  is Generic OpenAI API Compatible, endpoint `http://llama:8080/v1`, Responses
  API, model `ibm-granite/granite-4.1-3b-GGUF:Q4_K_M`, timeout 120 seconds,
  available to App Builder, not default for new apps. Preserve an existing
  compatible service; do not replace credentials. If absent, use the supported
  joint workspace-service/app import and verify catalog and agent assignment.

## Database and supporting objects

The exact fresh-schema DDL and PL/SQL contract is
[`../db/apex_supporting_objects.sql`](../db/apex_supporting_objects.sql).
Install its contents as `GENDEV` into the application's Supporting Objects as
an install script at sequence 10, and use the same DDL for a fresh schema. It
creates only `DOCUMENTATION_TAB`, `DOC_CHUNKS`, their listed primary, unique and
foreign-key constraints, index `I_FK_CHUNK_DOC`, package and body
`DOCUMENTATION_CHUNKER`, and view `KNOWLEDGE_SEARCH`. Do not create legacy GD
sample tables, views, rows or ORDS endpoint. The installer separately creates or verifies `GENDEV.DOC_CHUNKS_HNSW` on
`DOC_CHUNKS.CHUNK_EMBEDDING` after the app supporting objects exist, using
HNSW, cosine distance and target accuracy 95. The model produces 384-dimensional
FLOAT32 embeddings; reject incompatible stored vectors and preserve any
conflicting index. The current APEX Search Configuration uses exact search, so
an HNSW index does not by itself make that page use approximate search.
The ONNX model is a
separate prerequisite. The package uses a savepoint before validation and its
full chunk refresh, and rolls back to it on error. `GENDEV` needs the documented
vector/text privileges and `EXECUTE` on `DBMS_CRYPTO`. Do not rerun CREATE TABLE
or run a full chunk rebuild as installation on a populated schema. Compare
existing definitions and stop on incompatible objects; never drop or overwrite
uploaded documents or chunks to install the app.

## Page 0 and Page 1

Page 0 is an empty Global Page. Page 1 is Home, alias `HOME`, title `APEX GenDev
Ecosystem`, Standard page template. In breadcrumb bar sequence 10 place static
hero `APEX GenDev Ecosystem` with image `#APP_FILES#icons/app-icon-512.png`.
In body sequence 20 place hero `About this app`, icon `fa-info-circle-o`, with
three paragraphs explaining: upload PDFs, split into chunks, generate embeddings
and search by meaning; use Knowledge Sources, Vector Search, then RAG Search;
and that this is an APEX Generative AI Development playground. Body sequence 30
is static image region `GenDev illustrated`, image template and options
`#DEFAULT#`, `t-ImageRegion--auto`, `t-ImageRegion--cover`,
`t-ImageRegion--square`, `t-ImageRegion--noFilter`; image URL
`#APP_FILES#images/gendevrealms-modern.png`.

## Page 2: Knowledge Sources

Page 2 alias `KNOWLEDGE-SOURCES`, Standard template. Add a native Breadcrumb
region in `breadcrumbBar`, sequence 10, referencing the shared breadcrumb,
Title Bar template with `#DEFAULT#` and `t-BreadcrumbRegion--useBreadcrumbTitle`
and Breadcrumb component template. Body sequence 10 is an informational Hero
`About this page`, `fa-info-circle-o`, explaining PDF upload and that
Chunk and vectorise processes all documents and can take time. Body sequence 20
is Classic Report `Knowledge Sources`, local Table/View source
`DOCUMENTATION_TAB`, Standard region and report templates, no-padding region;
report options stretch, static row colors, row highlight, inline and hide no
pagination. Empty message `No data found.` Display `DOCUMENT_TITLE`,
`DOCUMENT_HASH`, and `FILENAME`. `ID` is an edit-icon link to page 3 passing
`P3_ID=#ID#` and reset pagination; ID is not sortable.

Create button `CREATE` in report edit slot links to page 3 and clears page 3
cache. A hot text button `chunk-and-vectorise` in the breadcrumb change slot
executes server-side code with processing indicator:

```plsql
BEGIN
    documentation_chunker.rebuild_all(p_embedding_model => 'ALL_MINILM_L12_V2');
END;
```

On `apexafterclosedialog` for the report, refresh the report; do not fire on
initialization.

## Page 3: Insert Knowledge Document

Page 3 alias `INSERT-KNOWLEDGE-DOCUMENT` is an unchained drawer modal dialog.
Its form region uses local Table/View `DOCUMENTATION_TAB`, supports insert,
update and delete, and has Blank with Attributes template. `P3_ID` is a hidden
numeric session-checksum-protected primary key. `P3_DOCUMENT_TITLE` is a text
field mapped to `DOCUMENT_TITLE`, maximum length 255. `P3_DATA` is a BLOB file
upload with MIME column `MIME_TYPE`, filename column `FILENAME`, and last-updated
column `UPDATED_AT`; `P3_DOCUMENT_HASH`, `P3_FILENAME`, `P3_MIME_TYPE`, and
`P3_UPDATED_AT` are hidden mapped fields. Use the floating optional label
style for visible fields. Place buttons in a Buttons Container footer: Cancel
cancels the dialog; Create submits an insert when ID is null; Apply Changes
submits an update when ID is present; Delete is shown when ID is present,
requires danger-style confirmation using `&APP_TEXT$DELETE_MSG!RAW.`, and skips
validation. Create and Apply Changes are hot.

Initialize the form before header (sequence 10), process form DML (20), then
run `Append hash` (30) and close the dialog (40) on CREATE, SAVE or DELETE.
The hash process runs the following after form processing:

```sql
UPDATE documentation_tab
   SET document_hash = lower(rawtohex(dbms_crypto.hash(data, dbms_crypto.hash_sh256)))
 WHERE id = :P3_ID;
```

## Page 6: Vector Search

Page 6 alias `VECTOR-SEARCH`, Standard template, uses the native Breadcrumb
layout defined for Page 2. Add native Search region `search-results` in the
body, sequence 20, Search Results Container template. Search page item is
`P6_SEARCH`, and search-as-you-type is false. Messages are `Please enter your
search term.` and `No results for your search term.` Its sequence-10 search
source `vector-search` points to shared Search Configuration `vector-search`;
do not enable initial results or a custom result-row template.

Place `P6_SEARCH`, a search-subtype text field, in the breadcrumb's Search
Field and Smart Filters slot, with Hidden label template, left alignment,
placeholder `Search...`, icon `fa-search`, options `#DEFAULT#`,
`t-Form-fieldContainer--stretchInputs`, `t-Form-fieldContainer--xlarge`, CSS
classes `mxw800` and `t-Form-fieldContainer--noPadding`, and unsaved-changes
warning ignored.

Create vector Search Configuration static ID `vector-search`, label
`Vector-Search`, using direct local Table/View source `KNOWLEDGE_SEARCH` (not
SQL Query). Embedding column `CHUNK_EMBEDDING`, provider
`LOCAL_ONNX_EMBEDDINGS`; key `CHUNK_ID`, title `DOCUMENT_TITLE`, description
`CHUNK_DATA`; icon source initials; return at most 10 results. Defaults not
explicitly configured in the app source must remain APEX 26.2 defaults.

## Page 7: RAG Search and agent

Page 7 alias `RAG-SEARCH`, Standard template and the same Breadcrumb. Body
sequence 10 is Hero `Search Your Documents` explaining local vector retrieval
and the AI service. Body sequence 20 is hot text-with-icon button
`START_RAG_CHAT`, label `Start chatting`, icon `fa-comments`, options
`#DEFAULT#`, `t-Button--iconRight`, CSS `rag-start-chat`. Body sequence 30 is
Blank with Attributes static region `Knowledge Base Chat`, CSS
`rag-chat-container`. Button trigger action Show AI Assistant uses agent
`rag-example`, display Inline, selector `.rag-chat-container`.

Create AI agent `rag-example`, name `RAG example`, service `LOCAL_GRANITE`,
system prompt `Answer using the retrieved passages; if they do not support an
answer, say so`, and a welcome message inviting questions about uploaded
Oracle documentation. Add on-demand Retrieve Data tool `retrieval`, parameter
`SEARCH_TEXT`, describing document-title, 500-character excerpt and vector
distance retrieval. Its SQL is:

```sql
select primary_key_1 as source_id, title,
       substr(description, 1, 500) as description, distance
from table(apex_search.search(
       p_search_static_ids => apex_t_varchar2('vector-search'),
       p_search_expression => :search_text))
order by distance
fetch first 5 rows only
```

## Page 9999: Login

Use a public Login page, alias `LOGIN`, title `APEX GenDev Ecosystem - Log In`,
Login page/region templates and app 512-pixel icon. Cursor focus is first item;
unsaved-change warning is off. Add `P9999_USERNAME` and `P9999_PASSWORD` with
hidden labels, user/key icons, placeholders, width 40, max length 100,
autocomplete `username`/`current-password` and request-only session state.
`P9999_REMEMBER` is a checkbox shown only when persistent cookies are enabled.
Hot Sign In button submits. Before header load the stored username cookie; after
submit send the username cookie with `lower(:P9999_USERNAME)` and remember
consent, invoke `APEX_AUTHENTICATION.LOGIN` with username and password, and
clear page cache, in that order.

## Installation and acceptance

1. Confirm runtime, workspace/schema mapping, `GENDEV` privileges, ONNX model,
   AI endpoint and workspace service. Inspect existing app 101 and objects.
2. If canonical source is absent, author it from this specification and tracked
   resources; if present, check it without overwriting user changes. Configure
   local deployment and generate workspace-provider components. Run source
   conformance and bundled SQLcl validation. Use the prescribed project scripts;
   repair a script defect and rerun it instead of bypassing a failed gate.
3. Import only after identity and supporting-object checks. On fresh install,
   install the supporting objects once; on an existing schema preserve data.
   Verify installed application identity, workspace, pages, navigation, native
   component types, source/mappings, agent/tool/service, model, package, view,
   constraints and index using public APEX and database metadata.
4. Functionally test a representative PDF upload, hash, chunk generation,
   submitted Vector Search, and RAG agent retrieval and response. Record what was
   actually tested and avoid logging documents, credentials, cookies or session
   IDs. Test the rendered pages visually separately when visual verification is
   requested. Compilation or import alone does not establish conformance.

The installer and acceptance scripts currently contain old-app checks and are
blocked pending migration. This specification does not assert that an automatic
fresh install, import, functional check or visual check has already succeeded.
