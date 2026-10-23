# APEX GenDev Ecosystem application

The sole local application source is `workdir/projects/apex-gendev-ecosystem/`, exported from the working APEX 26.2 instance after import. It is intentionally Git-ignored and must not be copied into the skill directory. The installer validates and imports this source after Database, ORDS/APEX, and VS Code are ready.

## Target

- Application: **APEX GenDev Ecosystem**
- Application ID: **100**; alias: `APEX-GENDEV-ECOSYSTEM`
- APEX workspace: `GENDEV` (create it if missing)
- Parsing schema: `GENDEV`
- Authentication: Oracle APEX Accounts
- Theme: Universal Theme

The `GENDEV` workspace is mapped to the `GENDEV` database schema. The workspace login is also `GENDEV`, with the fixed non-production playground password documented in the how-to. The APEX workspace account and database user are separate accounts with the same username. Import the app through database user `GENDEV` into this workspace.

## Pages

| Page | Purpose |
|---|---|
| 1, Home | Describes the local APEX/ORDS/Oracle Database setup, seeded knowledge data, and the VS Code SQL Developer workflow. |
| 2, Semantic Search | Searches the seeded knowledge chunks by vector similarity and displays each result's document title, chunk text, and vector distance. The page uses an APEX Search region backed by the `Knowledge-Search` vector search configuration. |
| 9999, Login | Oracle APEX Accounts sign-in page for the `GENDEV` workspace. |

The `Knowledge-Search` configuration searches `GENDEV.GD_KNOWLEDGE_SEARCH_V.EMBEDDING` with the `LOCAL_ONNX_EMBEDDINGS` provider (`GENDEV.ALL_MINILM_L12_V2`). It uses exact vector search with the cosine distance metric; maps `CHUNK_ID` as the key, `DOCUMENT_TITLE` as the title, and `CHUNK_TEXT` as the description; returns up to 100 rows; and temporarily sets `maxVectorDistance` to integer `1`.

The export uses APEXlang MMD `26.2.0+3479`. Use a SQLcl build that supports this MMD; the host's bundled SQLcl 26.2.1 was checked on 2026-10-23 and rejects it as unsupported. The playground SQLcl 26.3.0 understands the MMD but rejects the intended decimal `maxVectorDistance: 0.8` during `apex validate` with `Invalid integer`. To keep the native Search Configuration importable, the source temporarily uses integer `1`. This broadens the distance cutoff and can include weaker matches. Restore `0.8` from the official APEX export after SQLcl accepts decimal values.

### Page 2 settings

Recreate these settings from the current workspace export; they are part of the application behavior:

- The native Search Results region has Static ID `search-results` and uses the `Knowledge-Search` search configuration.
- Search item: `P2_SEARCH`, in the breadcrumb's Search Field and Smart Filters slot, with placeholder `Search...`.
- Search runs when submitted, not while typing (`searchAsYouType: false`). `P2_SEARCH` stores state per request so an old term is not retained as persistent session state.
- Results use lazy loading and pagination, show 15 rows per page, and do not show a result count.
- The region has **Custom Layout** enabled. Use the complete Result Row Template below. It preserves APEX's standard title and chunk description layout and adds the diagnostic vector distance. There is no conditional color logic or spinner in the current page export.

````html
<!-- Temporary diagnostic: show vector distance while maxVectorDistance is 1 because APEXlang rejects decimal 0.8. Remove this line and the distance block after the compiler bug is fixed. -->
<div class="a-ResultsItem &RESULT_CSS_CLASSES!ATTR.">
  {if ?ICON_VALUE/}
    {case ICON_TYPE/}
      {when INITIALS/}
        <div class="a-ResultItem-initials u-color-var">&ICON_VALUE.</div>
      {when URL/}
        <div class="a-ResultItem-image"><img src="&ICON_VALUE!ATTR." alt="&TITLE!ATTR." /></div>
      {when CLASS/}
        <div class="a-ResultItem-icon u-color-var"><span class="fa &ICON_VALUE!ATTR." aria-hidden="true"></span></div>
    {endcase/}
  {endif/}
  <div class="a-ResultsItem-content">
    <div class="a-ResultsItem-header">
      {if ?LINK/}
        <span class="a-ResultsItem-title"><a href="&LINK!ATTR.">&TITLE.</a></span>
      {else/}
        <span class="a-ResultsItem-title">&TITLE.</span>
      {endif/}
      {if ?BADGE/}<span class="a-ResultsItem-badge">&BADGE.</span>{endif/}
    </div>
    {if ?SUBTITLE/}<div class="a-ResultsItem-subTitle">&SUBTITLE.</div>{endif/}
    {if ?DESCRIPTION/}<div class="a-ResultsItem-description">&DESCRIPTION.</div>{endif/}
    {if ?DISTANCE/}
      <div class="a-ResultsItem-misc js-search-distance">
        Distance: <strong>&DISTANCE.</strong>
      </div>
    {endif/}
    {if ?HAS_CUSTOM_ATTRS/}
      <div class="a-ResultsItem-attributes">
        {if ?CUSTOM_01/}<span class="a-ResultsItem-attribute">&CUSTOM_01.</span>{endif/}
        {if ?CUSTOM_02/}<span class="a-ResultsItem-attribute">&CUSTOM_02.</span>{endif/}
        {if ?CUSTOM_03/}<span class="a-ResultsItem-attribute">&CUSTOM_03.</span>{endif/}
      </div>
    {endif/}
    {if ?LAST_MODIFIED/}<div class="a-ResultsItem-misc">&LAST_MODIFIED.</div>{endif/}
  </div>
</div>
````

### Vector search data required

The current APEX export already configures `LOCAL_ONNX_EMBEDDINGS` to use `GENDEV.ALL_MINILM_L12_V2` and sets `maxVectorDistance` to `1`. These are not the first things to blame if searches return no results. Importing the APEX application does not create the database's sample knowledge rows or embeddings. The database setup must seed eight active knowledge chunks with non-null embeddings and create `GD_KNOWLEDGE_SEARCH_V`; the view filters to active sources. Run `skills/apex-gen-dev-ecosystem/db/init/99_validation.sql` before importing the app to confirm the rows, model availability, and that a known nearest-chunk query returns results. The application installer repeats that vector query with the configured cutoff of `1` and refuses to import if it returns no match.

## Install and verify

1. Wait for the database, ORDS/APEX, VS Code, and the `GENDEV` schema to be ready.
2. Create the `GENDEV` APEX workspace and schema mapping when they do not exist.
3. Run `skills/apex-gen-dev-ecosystem/db/init/99_validation.sql`. Confirm eight seeded knowledge chunks, the ONNX model, non-null embeddings, and rows from the nearest-chunk query.
4. Validate `workdir/projects/apex-gendev-ecosystem/` with the installed SQLcl APEXlang compiler.
5. Connect as database user `GENDEV` and import application 100 into workspace `GENDEV` as parsing schema `GENDEV`. If ID 100 already belongs to this canonical app, update it from this source. If a different app uses ID 100, preserve it and stop.
6. Verify the application name, workspace, expected pages, Page 2 settings and row template, vector search configuration and provider, seeded data, and local application URL. Test a known phrase from the seeded knowledge chunks.

Use the [APEXlang export guidance](APEXlang_export.md) before generating a new official export. Keep timestamped SQL output under `workdir/projects/sql_export/`; refresh the APEXlang source in place so only one application copy remains.
