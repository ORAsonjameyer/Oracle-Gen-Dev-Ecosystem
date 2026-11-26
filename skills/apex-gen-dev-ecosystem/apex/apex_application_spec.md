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

The supplied App 100 exports, `apex-gendev-ecosystem.zip` (APEXlang) and
`f100.sql` (SQL), are the reference for this app. Use the APEXlang export to
compare page and shared-component settings and the SQL export to cross-check
them. The playground supplies its own `GENDEV` deployment settings and
provisions its workspace services from the configuration below.

When App 100 changes in APEX Builder, use the [application skill's snapshot
workflow](SKILL.md#capture-changes-from-apex-builder) to compare the installed
app and update the specification and generator together. The snapshot and
generated APEXlang files live under Git-ignored `workdir/`.

## Application shell and shared components

- Application ID **100**, name **APEX GenDev Ecosystem**, alias
  `APEX-GENDEV-ECOSYSTEM`, workspace and parsing schema `GENDEV`. The deployment
  JSON sets `workspace.name` to `GENDEV`, `app.id` to `100`, and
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
  RAG Search (page 7, `fa-comments`, 40); ORDS RAG (page 8, `fa-cloud`, 50). The breadcrumb contains Home,
  Knowledge Sources, Vector Search, RAG Search and ORDS RAG pointing to those pages.
  Navigation bar shows `&APP_USER.` with `fa-user`, an authenticated-only
  separator, and authenticated-only Sign Out with `fa-sign-out` and
  `&LOGOUT_URL.`. Include static BOOLEAN LOV: Yes/TRUE (1), No/FALSE (2).
- Register application static image `images/gendevrealms-modern.png` from
  [`images/gendevrealms-modern.png`](../../../images/gendevrealms-modern.png),
  and `images/apex-gendev-ecosystem-logo.png` from
  [`images/apex-app/apex-gendev-ecosystem-logo.png`](../../../images/apex-app/apex-gendev-ecosystem-logo.png).
  Register the five `icons/app-icon-*.png` files from
  [`images/apex-app/icons/`](../../../images/apex-app/icons/). The 512-pixel
  icon appears only beside the app title on Home. These are image assets, not an app export.
- Use workspace vector provider `LOCAL_ONNX_EMBEDDINGS`, database ONNX model
  `GENDEV.ALL_MINILM_L12_V2`. The existing workspace service `LOCAL_GRANITE`
  is Generic OpenAI API Compatible, endpoint `http://llama:8080/v1`, Responses
  API, model `ibm-granite/granite-4.1-3b-GGUF:Q4_K_M`, timeout 120 seconds,
  available to App Builder, not default for new apps. Preserve an existing
  compatible service; do not replace credentials. If absent, use the supported
  joint workspace-service/app import and verify catalog and agent assignment.
  The application itself must also select `LOCAL_GRANITE` as its AI service,
  as in the previous App 100, and the assignment must be verified.

## Database and supporting objects

The exact fresh-schema DDL and PL/SQL contract is
[`skills/apex-gen-dev-ecosystem/db/apex_supporting_objects.sql`](../db/apex_supporting_objects.sql).
Install its contents as `GENDEV` into the application's Supporting Objects as
an install script at sequence 10, and use the same DDL for a fresh schema. It
creates only `DOCUMENTATION_TAB`, `DOC_CHUNKS`, their listed primary, unique and
foreign-key constraints, index `I_FK_CHUNK_DOC`, package and body
`DOCUMENTATION_CHUNKER`, and view `KNOWLEDGE_SEARCH`. Preserve the prior demo
sample data as specified in **Demo data and repeatability** below. The knowledge
seed and authenticated ORDS endpoint use this schema. The installer separately
creates the five prior business-example tables when absent and seeds them only
when empty; existing data are preserved and incompatible or incomplete examples
stop installation. Do not claim a complete fresh installation until all
acceptance checks pass. The installer creates or verifies
`GENDEV.DOC_CHUNKS_HNSW` on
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

## Demo data and repeatability

A clean installation includes both the earlier business examples (departments,
customers, products, orders and order items) and the knowledge examples. The
knowledge examples cover APEX Gen Dev Playground, Grounded Application
Development, ORDS Vector Gateway and Enterprise Knowledge Governance, with the
previous eight searchable text chunks. Maintain the content and source context
from the [previous sample seed](../db/reference/030_db_sample_data.sql) rather
than silently replacing it with test fixtures. The seed helpers read that file
and the [previous schema](../db/reference/010_db_schema.sql) as inputs. The
installer does not execute the historical SQL as-is. The current
`KNOWLEDGE_SEARCH` view and ORDS retrieval must both reach
those knowledge examples. Retain the ability to upload and search additional
user documents.

Seed data only after its required tables and the ONNX model exist, and before
claiming that search and RAG are ready. Keep installation idempotent: identify
repository-provided samples reliably, insert missing examples without silently
rewriting existing rows, and do not delete or rebuild user-owned documents or
chunks. An existing schema may contain data from the earlier app. Inspect it,
preserve it, and stop with a clear conflict if a safe mapping cannot be proven.
Do not use a volume reset as a migration or seed mechanism.
[`db_seed_business.py`](../db/seed/db_seed_business.py) and
[`db_seed_knowledge.py`](../db/seed/db_seed_knowledge.py) provision the demo data.
Their behavior on a fully fresh installation remains a separate acceptance check.

## Page 0 and Page 1

Give every visible page a brief English introduction as its first content,
after any page title and before inputs, buttons, forms or results.
Use plain language, identify the first action and offer an example when useful.
Home guides users to sample data and Vector Search; Knowledge Sources explains
upload and indexing; the PDF dialog explains Create and Apply Changes; Vector
Search gives a sample search; RAG Search gives a sample question; ORDS RAG
explains retrieval, answer generation and source checking. Login points to the
playground setup guide without printing credentials. Keep Global Page 0 empty.
Use Standard introduction cards with a visible heading and no decorative logo
or icon. On the main pages, cap content at 64 rem. Center it on task pages
and align it to the leading content edge on Home. Keep
the PDF drawer and sign-in form compact; hide the sign-in template's logo.
Give page titles a larger, bold type style and use a smaller bold style for
section and dialog headings. Scale both within bounded sizes for narrow and
wide screens, and preserve the native heading elements.

Page 0 is an empty Global Page. Page 1 is Home, alias `HOME`, title `APEX GenDev
Ecosystem`, Standard page template. In breadcrumb bar sequence 10 place static
hero `APEX GenDev Ecosystem` with image `#APP_FILES#icons/app-icon-512.png`.
In body sequence 20 place `About this app` using the Standard region template
without an icon. Explain how PDFs become searchable passages and how those
passages help AI answer questions. Point out that samples are ready to use.
In body sequence 30, place two demo cards in the Blank with Attributes region
`APEX GenDev AI Demos`. The **Oracle AI Database** card uses the original
illustration's blue and violet palette for PDFs → Embeddings → Vector Search.
Link to Knowledge Sources (page 2) and Vector Search (page 6) with a sample
query. The **Oracle APEX AI** card uses the turquoise APEX GenDev palette and
cubes icon for Question → AI Agent → Answer + sources. Introduce the local
`LOCAL_GRANITE` service. Link to RAG Search (page 7) as **Try the APEX AI
Agent** and to the separate ORDS RAG demo (page 8) as **ORDS RAG**.
On wider screens, the flow sits to the left of its explanation and links.
Stack them when the content area is too narrow for both columns.
In body sequence 40, put the original graphic
`#APP_FILES#images/gendevrealms-modern.png` in a Blank with Attributes region
with a collapsed **Show the full ecosystem** disclosure. Align all three
regions to the same leading edge and cap them at 64 rem.

## Page 2: Knowledge Sources

Page 2 alias `KNOWLEDGE-SOURCES`, Standard template. Add a native Breadcrumb
region in `breadcrumbBar`, sequence 10, referencing the shared breadcrumb,
Title Bar template with `#DEFAULT#` and `t-BreadcrumbRegion--useBreadcrumbTitle`
and Breadcrumb component template. Body sequence 10 is a Standard region
`About this page`, explaining PDF upload and that
Chunk and vectorise processes all documents and can take time. Body sequence 20
is Classic Report `Knowledge Sources`, local Table/View source
`DOCUMENTATION_TAB`, Standard region and report templates, no-padding region;
report options stretch, static row colors, row highlight, inline and hide no
pagination. Empty message `No data found.` Display `DOCUMENT_TITLE`,
`DOCUMENT_HASH`, and `FILENAME`. `ID` is an edit-icon link to page 3 passing
`P3_ID=#ID#` and reset pagination; ID is not sortable.

Create button `CREATE` in report edit slot links to page 3 and clears page 3
cache. Place the hot text button `chunk-and-vectorise` after Create in the
report edit slot, so both actions appear below the introduction. It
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

Place `P6_SEARCH`, a search-subtype text field, in the native Search region's
Search Field slot below the introduction, with Hidden label template, left alignment,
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
sequence 10 is a Standard region `Search Your Documents` explaining retrieval
and generation in plain language with a sample question.
Body sequence 20 is the `Chat actions` region containing the hot text-with-icon button
`START_RAG_CHAT`, label `Start chatting`, icon `fa-comments`, options
`#DEFAULT#`, `t-Button--iconRight`, CSS `rag-start-chat`. Body sequence 30 is
Blank with Attributes static region `Knowledge Base Chat`, CSS
`rag-chat-container`. The introduction, action and chat share a centered
maximum width of 64 rem. Button trigger action Show AI Assistant uses agent
`rag-example`, display Inline, selector `.rag-chat-container`.

Create the Shared Components AI agent `rag-example` with display name
`Knowledge Base Agent`, service `LOCAL_GRANITE`,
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

## Page 8: ORDS RAG

Explain the flow in three steps: retrieve passages through protected ORDS,
generate an answer with local Granite, and check the retrieved sources.
Use centered panels with a common maximum width of 64 rem and a responsive
step layout. Give the required question field full panel width, a comfortable
minimum height and an example prompt. Separate the answer and sources visually,
preserve line breaks, and explain how to read the vector distance.

Page 8 calls the protected ORDS knowledge retrieval endpoint using the APEX
Web Credential `ORDS_RAG` and its OAuth token endpoint, parses returned
passages and distances, and uses the application AI service to produce a
grounded answer. Display the answer and retrieved sources separately. The
page requires an authorized OAuth client, a database network ACL for ORDS,
and an available application AI service. Keep the endpoint authenticated and
store client secrets in APEX Web Credentials, not in source or logs.
[`db_provision_ords_rag.py`](../db/ords/db_provision_ords_rag.py) provisions and checks
the authenticated endpoint, which reads from `KNOWLEDGE_SEARCH`. A submitted
question must return an answer grounded in the retrieved passages and display
their sources and distances. The authenticated backend retrieval check and
the full page interaction are separate acceptance checks.

## Page 9999: Login

Use a public Login page, alias `LOGIN`, title `APEX GenDev Ecosystem - Log In`,
Login page/region templates without a logo. Cursor focus is first item;
unsaved-change warning is off. Add `P9999_USERNAME` and `P9999_PASSWORD` with
hidden labels, user/key icons, placeholders, width 40, max length 100,
autocomplete `username`/`current-password` and request-only session state.
`P9999_REMEMBER` is a checkbox shown only when persistent cookies are enabled.
Hot Sign In button submits. Before header load the stored username cookie; after
submit send the username cookie with `lower(:P9999_USERNAME)` and remember
consent, invoke `APEX_AUTHENTICATION.LOGIN` with username and password, and
clear page cache, in that order.

## Installation and acceptance

The following are requirements for the rebuild, not a claim that they have
already passed. Run source and target checks before import. Report an incomplete
acceptance check and do not claim completion until it passes. Report unit, live
functional, and visual checks separately.

Normal installation can conclude **Ready for local use** after the required
automated readiness checks. The readiness mode still fails if a check actually
fails. Full metadata review, browser interactions, visual acceptance, and the
official export remain separate from readiness.

### Fresh installation

1. Start and verify the project's Database (including ONNX), ORDS/APEX,
   VS Code/SQLcl, and local Granite in that order. Once all four are ready,
   provision the `GENDEV` workspace, user and schema mapping, and prepare the
   compatible `LOCAL_GRANITE` service. Verify vector privileges, `DBMS_CRYPTO`
   access and the app-level and agent service assignments through supported
   interfaces.
2. With no existing app source, generate app 100 from this specification and
   tracked resources. Validate the source using bundled SQLcl. Before importing,
   verify that application ID 100 is available or belongs to this application;
   stop if an unrelated application occupies it.
3. Import through the `GENDEV` account and install supporting objects safely.
   On the fresh, empty `DOC_CHUNKS` table create and verify the HNSW index with
   cosine distance and accuracy 95. The importer provisions the documented
   sample data, checks the populated index uses 384-dimensional FLOAT32
   vectors, and enables authenticated ORDS retrieval. Use the same checks
   for a standalone app import.
4. Compare local source and installed public APEX/database metadata with the
   entire specification, including navigation, pages, supporting objects,
   components, AI model/services, and index. Do not label a partial comparison
   as complete. Run the prescribed validation, import, verification and official
   export workflow; verify the staged export before refreshing local source.
5. Test the actual Page 3 PDF upload and confirm its stored file and hash. Run
   chunking and check embeddings. Submit a Page 6 search and confirm rendered
   results. Use a uniquely tagged temporary fixture independent of the sample
   data, and clean up only that fixture. Verify retrieval independently, then
   submit a question through the Page 7 assistant and verify a grounded response.
   Test Page 8 through authenticated ORDS, including sources and distances.
   Keep document contents, credentials, cookies and session IDs out of logs.

### Reuse of an existing schema

With existing documents, chunks, sample data and the HNSW index in place, record
an appropriate redacted inventory and run the prescribed workflow again. Verify
that data and compatible objects are unchanged, samples are not duplicated,
and the index is reused. Reject incompatible objects or an unrelated app ID
without dropping or overwriting them. Confirm that the isolated search fixture
is removed after both successful and failed checks. Do not infer data integrity
from row counts alone.

### Visual acceptance

Use the [manual acceptance guide](SKILL.md#manual-acceptance) to exercise the
installed app. Record results for the current deployment.

After the functional workflow, inspect Home, Knowledge Sources, PDF upload,
Vector Search, the Page 7 assistant, ORDS RAG and Login in a browser. Check
layout, navigation, labels, error and empty states, and readable sources on a
normal desktop viewport. Record visual findings separately from functional and
unit-test results. Browser inspection is a separate acceptance step; automated
setup does not open a browser.

The current verifier reports incomplete acceptance until the actual Page 3
PDF upload and Page 7 assistant interaction are verified. A successful
generator run proves the fresh APEXlang source compiles; it does not establish
that the isolated fresh installation, import, export and visual checks pass.
