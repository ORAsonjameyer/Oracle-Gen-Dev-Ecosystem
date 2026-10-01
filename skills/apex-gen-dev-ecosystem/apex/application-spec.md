# APEX GenDev Ecosystem application specification

This document specifies the application represented by the current tracked
[`APEXlang_export/`](APEXlang_export/) source. Recreate that application and its
workspace components without adding features from older descriptions of the
playground. The `.apx` files remain the authority for exact APEXlang syntax,
component identifiers, template options, generated metadata, and OCI identifiers.

## Target and source layout

- Target Oracle APEX 26.1 and APEXlang metadata build `26.1.0+3102`.
- Create application **APEX GenDev Ecosystem**, APEXlang identifier
  `APEX-GENDEV-ECOSYSTEM`, with application ID **100** and parsing schema
  `GENDEV`. The destination workspace must be supplied for the target APEX
  instance; it is not fixed by this export.
- Preserve the source layout: `.apex/apexlang.json`, `application.apx`,
  `deployments/default.json`, `page-groups.apx`, `pages/`,
  `shared-components/`, and `workspace-components/`.
- Use Universal Theme 42, base theme `ut-26.1`, current style **Iris**, side
  navigation, and Font APEX icons. Use the five exported PNG app icons, including
  `icons/app-icon-512.png` on Home and Login.
- Set page 1 as Home, page 9999 (`LOGIN`) as Login, and page 0 as the empty
  Global Page. Authenticate with **Oracle APEX Accounts**. Preserve the
  `APP_NAME` substitution value `APEX GenDev Ecosystem` and the exported
  application settings in [`application.apx`](APEXlang_export/application.apx).

## Pages and behavior

| Page | Required components and behavior |
| --- | --- |
| 0, Global Page | Empty page declaration; no regions or processes. |
| 1, Home (`HOME`) | Standard page. Hero region named **APEX GenDev Ecosystem** with the app icon in the breadcrumb bar. Intro static HTML region describes database vectors, grounded retrieval, the AI Assistant, and local Knowledge Search. |
| 2, AI Assistant (`AI-ASSISTANT`) | Breadcrumb region; `P2_PROMPT` text field; `P2_ANSWER` display-only item with Markdown formatting and CLOB session state; **Ask Ai** button (`ASK_AI`); one `generateTextWithAi` process named **Generate Text with AI** that sends `P2_PROMPT` to `@gendevplaygroundaiservice` and places the response in `P2_ANSWER`. |
| 3, Vector Search (`VECTOR-SEARCH`) | Breadcrumb region with `P3_SEARCH` search text field; Search Results region using the `@vector-search` search configuration. Search as you type is disabled. Preserve the exported empty-query and no-results messages. |
| 9999, Login (`LOGIN`) | Public login page using the Universal Theme login template and app icon. Include `P9999_USERNAME`, request-scoped `P9999_PASSWORD`, and `P9999_REMEMBER` when persistent cookies are enabled. Read the username cookie before the page header; submit through `APEX_AUTHENTICATION.LOGIN`; send the username cookie and clear page cache as exported. |

Pages 1–3 use checksum-protected arguments and disable form autocomplete, as
specified in their page exports. Page 9999 is public and also uses
checksum-protected arguments. Preserve the actual page item, button, process,
and region definitions in [`pages/`](APEXlang_export/pages/).

## Shared application components

- Create **Navigation Menu** entries, in order, for Home (page 1), AI
  Assistant (page 2), and Vector Search (page 3). Create a **Navigation Bar**
  user menu showing `&APP_USER.` and, for authenticated users, a separator and
  Sign Out link using `&LOGOUT_URL.`.
- Create the shared **Breadcrumb** with entries for Home, AI Assistant, and
  Vector Search, each targeting its matching page.
- Create the `oracle-apex-accounts` authentication scheme and select it at the
  application level. Preserve the exported `administration-rights`
  authorization scheme, whose PL/SQL body currently returns `true`; do not
  infer an administrator role check that is absent from the export.
- Create the `BOOLEAN` static LOV with Yes/`TRUE` and No/`FALSE`, the
  `Commented Out` build option, exported component settings, and the Universal
  Theme declaration. The exported component settings include checkbox unchecked
  value `N` and switch on value `Y`.
- Include the five icon assets declared in
  [`static-files.apx`](APEXlang_export/shared-components/static-files.apx).

## Local vector search

- Create vector provider `all-minilm-l12-v2`, named `all_MiniLM_L12_v2`, of
  type `databaseOnnxModel`, using model `ALL_MINILM_L12_V2`.
- Create search configuration `vector-search`, named `Vector-Search`, of type
  `vector`. Search `GD_KNOWLEDGE_SEARCH_V` using the `EMBEDDING` column and the
  vector provider above. Use approximate search with target accuracy **95**.
- Map `CHUNK_ID` as primary key, `DOCUMENT_TITLE` as title, and `CHUNK_TEXT`
  as description. Use initials for the icon and return at most **100** rows.
- The `GENDEV` schema must contain the ONNX model and
  `GD_KNOWLEDGE_SEARCH_V`. The view joins knowledge chunks, documents, and
  sources, includes only sources with status `ACTIVE`, and exposes the mapped
  columns. The chunk embedding is `VECTOR(384, FLOAT32)`; the repository also
  creates a cosine HNSW index with target accuracy 95. See the
  [database initialization scripts](../db/init/).
- Local vector search does not require an external provider credential.

## OCI Generative AI workspace components

- Create OCI Web Credential
  `credentials-for-gendevplaygroundaiservice`. Preserve its exported OCI user
  OCID, tenancy OCID, and public key fingerprint from the
  [credential source](APEXlang_export/workspace-components/credentials/credentials-for-gendevplaygroundaiservice.apx).
- Create Generative AI Service `gendevplaygroundaiservice`, named
  `GenDevPlaygroundAIService`, with provider `ociGenAI` and base endpoint
  `https://inference.generativeai.eu-frankfurt-1.oci.oraclecloud.com`.
  Reference the Web Credential above. Preserve the exported additional-data
  compartment ID, on-demand serving mode, model ID
  `cohere.command-a-03-2025`, and **Default for New Apps** setting from the
  [service source](APEXlang_export/workspace-components/generative-ai-services/gendevplaygroundaiservice.apx).
- The OCI private key is absent from the APEXlang export. Supply it to the
  corresponding Web Credential in the destination APEX workspace after the
  credential exists, then test the Generative AI Service connection. Keep the
  key out of this specification and tracked application files.
- The AI Assistant requires a working OCI Generative AI Service. The Home,
  Login, and local Vector Search pages do not depend on that remote service.

## Reproduction and acceptance

1. Prepare the APEX 26.1 runtime and the `GENDEV` database objects above.
   Supply the destination workspace and confirm that application ID 100 is
   available, or explicitly decide how to handle an existing application.
2. Recreate the application and workspace components from the tracked
   `APEXlang_export/` layout. Keep the cross references between page 2,
   `gendevplaygroundaiservice`, its Web Credential, page 3, the search
   configuration, and the vector provider intact.
3. Validate the APEXlang source with the repository's
   [`validate_apexlang.sh`](validate_apexlang.sh), then perform an approved live
   import. The validator copies the app and shared components to a temporary
   directory; workspace component setup and OCI secret provisioning need
   separate verification.
4. Verify Home and Login render, a workspace account can sign in and out,
   Vector Search returns rows from `GD_KNOWLEDGE_SEARCH_V`, and AI Assistant
   produces a response after the OCI credential and service are configured.
5. Compare the resulting page numbers, component references, theme, workspace
   objects, and behavior with the `.apx` source. Do not add an AI Agent or an
   Interactive Report: neither is present in this export.
