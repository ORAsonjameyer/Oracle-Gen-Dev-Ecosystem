# APEX GenDev Ecosystem application

The sole local application source is `workdir/projects/apex-gendev-ecosystem/`, generated from an official SQLcl starter and this specification, then refreshed from the working APEX 26.2 instance after import. It is intentionally Git-ignored and must not be copied into the skill directory. The installer validates and imports this source after Database, ORDS/APEX, and VS Code are ready.

This specification captures the user-provided working export for the application
shell and Page 2; the original ZIP is not needed for a new installation. Preserve its component types, options, source behavior, and row template
when rebuilding. Local deployment additionally sets workspace `GENDEV`, permits
debugging, and assigns the required `LOCAL_GRANITE` service.

## Target

- Application: **APEX GenDev Ecosystem**
- Application ID: **100**; alias: `APEX-GENDEV-ECOSYSTEM`
- APEX workspace: `GENDEV` (create it if missing)
- Parsing schema: `GENDEV`
- Authentication: Oracle APEX Accounts
- Theme: Universal Theme
- Debugging: **Allowed**. Set `app.runtime.debugging: true` in the deployment
  configuration and verify `APEX_APPLICATIONS.DEBUGGING = 'Allowed'` after import.

The `GENDEV` workspace is mapped to the `GENDEV` database schema. The workspace login is also `GENDEV`, with the fixed non-production playground password documented in the how-to. The APEX workspace account and database user are separate accounts with the same username. Import the app through database user `GENDEV` into this workspace.

## Pages

| Page | Purpose |
|---|---|
| 0, Global Page | Empty global page referenced by the application. |
| 1, Home | Describes the local APEX/ORDS/Oracle Database setup, seeded knowledge data, and the VS Code SQL Developer workflow. |
| 2, Semantic Search | Searches the seeded knowledge chunks by vector similarity and displays each result's document title, chunk text, and vector distance. The page uses an APEX Search region backed by the `Knowledge-Search` vector search configuration. |
| 9999, Login | Oracle APEX Accounts sign-in page for the `GENDEV` workspace. |

The `Knowledge-Search` configuration searches `GENDEV.GD_KNOWLEDGE_SEARCH_V.EMBEDDING` with the `LOCAL_ONNX_EMBEDDINGS` provider (`GENDEV.ALL_MINILM_L12_V2`). It uses exact vector search with the cosine distance metric; maps `CHUNK_ID` as the key, `DOCUMENT_TITLE` as the title, and `CHUNK_TEXT` as the description; returns up to 100 rows; and temporarily sets `maxVectorDistance` to integer `1`.

### Required direct view source

In APEX Builder, Source Type must be **Table**, with schema `GENDEV` and the view `GD_KNOWLEDGE_SEARCH_V` selected directly. APEX uses the Table source type for both tables and views. Do not implement this as **SQL Query**, even if the query selects the same columns from the same view. Source type is part of the required application configuration.

```apexlang
source {
    type: tableView
    tableOwner: GENDEV
    tableName: GD_KNOWLEDGE_SEARCH_V
}
```

An official APEXlang export may omit `source.type` because `TABLE` is the
default. An omitted default is acceptable only with the installed `TABLE`/view
metadata verification below; an explicit `sqlQuery` is never acceptable.

The bundled SQLcl 26.3 compiler spells the direct Table/View source `tableView`
(mapped to APEX `TABLE`). For a vector search configuration, omit `source.location`:
local database access is implicit. `type: table` and `location: localDatabase`
are rejected by this compiler; this syntax correction does not permit SQL Query.

Verify the installed `APEX_APPL_SEARCH_CONFIGS` row: effective local location (`LOCATION_CODE` is `NULL` for a vector source without a location selector, or `LOCAL`), `QUERY_TYPE_CODE = 'TABLE'`, effective owner `GENDEV`, and `TABLE_NAME = 'GD_KNOWLEDGE_SEARCH_V'`. The object must exist as a view in `ALL_VIEWS`. A working SQL query against the view does not pass this requirement. Run [apex_verify_search_source.sql](apex_verify_search_source.sql) after import and require `SEARCH_SOURCE_CONTRACT_VERIFIED` before reporting completion or promoting an export.

Preserve the working export's navigation menu options (`#DEFAULT#`,
`js-defaultCollapsed`, `js-navCollapsed--hidden`, `t-TreeNav--styleA`), Iris
theme style, global page 0, format masks `DS`, `allowFeedback: true`,
`compatibilityMode: 24.2`, `allowBotAccess: true`, and `modernizeApp: true`.
The Search Configuration uses `iconSource: initials`. Preserve Universal Theme
base `ut-26.1`, `addBuiltWithApexToFooter: false`, home target page 1, login target
`LOGIN`, and the `@navigation-menu` / `@navigation-bar` list references and
Side Navigation Menu / Navigation Bar templates.

The export uses APEXlang MMD `26.2.0+3479`. Use a SQLcl build that supports this MMD; the host's bundled SQLcl 26.2.1 was checked on 2026-10-23 and rejects it as unsupported. The playground SQLcl 26.3.0 understands the MMD but rejects the intended decimal `maxVectorDistance: 0.8` during `apex validate` with `Invalid integer`. To keep the native Search Configuration importable, the source temporarily uses integer `1`. This broadens the distance cutoff and can include weaker matches. Restore `0.8` from the official APEX export after SQLcl accepts decimal values.

### Page 2 settings

Recreate these settings from this specification; they are part of the application behavior:

- Page 2 has title `Knowledge-Search`, the Standard page template, and a native Breadcrumb region referencing `@breadcrumb` in `breadcrumbBar`. Use Title Bar with `#DEFAULT#` and `t-BreadcrumbRegion--useBreadcrumbTitle`, plus the Breadcrumb component template. Do not substitute a Static Content region.
- The native Search Results region has Static ID `search-results`, uses Search Results Container in the body slot, and references the `Knowledge-Search` search configuration. Leave `htmlDomId` unset, as in the working export.
- The search source is named and identified `Knowledge-Search` / `knowledge-search`, sequence 10. Leave `useAsInitialResult` at its default `false`; do not enable it.
- Set `noQueryEnteredMessage` to `Please enter your search term.` and `noResultsFoundMessage` to `No results for your search term.`
- Bind the Search region with `settings.searchPageItem: P2_SEARCH`. Set the text field subtype to `search`.
- Search item: `P2_SEARCH`, in the breadcrumb's Search Field and Smart Filters slot, with placeholder `Search...`, left label/layout alignment, and Hidden label template. Preserve template options `#DEFAULT#`, `t-Form-fieldContainer--stretchInputs`, and `t-Form-fieldContainer--xlarge`; CSS classes `mxw800` and `t-Form-fieldContainer--noPadding`; search icon `fa-search`; and `warnOnUnsavedChanges: ignore`.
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

The current APEX export already configures `LOCAL_ONNX_EMBEDDINGS` to use `GENDEV.ALL_MINILM_L12_V2` and sets `maxVectorDistance` to `1`. These are not the first things to blame if searches return no results. Importing the APEX application does not create the database's sample knowledge rows or embeddings. The database setup must seed eight active knowledge chunks with non-null embeddings and create `GD_KNOWLEDGE_SEARCH_V`; the view filters to active sources. Run `skills/apex-gen-dev-ecosystem/db/init/099_db_validation.sql` before importing the app to confirm the rows, model availability, and that a known nearest-chunk query returns results. The application installer repeats that vector query with the configured cutoff of `1` and refuses to import if it returns no match.

## Install and verify

1. Wait for the database, ORDS/APEX, VS Code, and the `GENDEV` schema to be ready.
2. Create the `GENDEV` APEX workspace and schema mapping when they do not exist. Verify the model endpoint and any existing Granite workspace service. A missing service is included as an APEXlang workspace component in the joint app import, followed by mandatory catalog, assignment and functional AI checks.
3. Run `skills/apex-gen-dev-ecosystem/db/init/099_db_validation.sql`. Confirm eight seeded knowledge chunks, the ONNX model, non-null embeddings, and rows from the nearest-chunk query.
4. Validate `workdir/projects/apex-gendev-ecosystem/` with the installed SQLcl APEXlang compiler.
5. Connect as database user `GENDEV` and import application 100 into workspace `GENDEV` as parsing schema `GENDEV`. If ID 100 already belongs to this canonical app, update it from this source. If a different app uses ID 100, preserve it and stop.
6. Verify the application name, workspace, expected pages 0/1/2/9999, Page 2 settings and row template, vector search configuration and provider, seeded data, and local application URL. Test a known phrase from the seeded knowledge chunks.
7. Test the authenticated native Page 2 Search region AJAX endpoint with `dev`, using the request emitted by the installed APEX search widget. Require one configuration, eight seeded results, and eight nonempty rendered HTML rows. `APEX_SEARCH.SEARCH` returning rows is a separate database/API check and cannot replace this page test. Keep credentials, cookies, session IDs, and AJAX identifiers in memory and out of logs. This HTTP check does not require browser automation and does not establish visual browser correctness.

Use the [APEXlang export guidance](apex_export_guide.md) before generating a new official export. Keep timestamped SQL output under `workdir/projects/sql_export/`; refresh the APEXlang source in place so only one application copy remains.
