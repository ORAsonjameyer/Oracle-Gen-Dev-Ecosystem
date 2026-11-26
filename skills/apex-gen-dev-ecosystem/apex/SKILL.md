---
name: apex-gen-dev-app
description: Maintain and verify the canonical APEX GenDev Ecosystem application.
---

# APEX GenDev application

The [specification](apex_application_spec.md), generator, supporting SQL and
tracked assets define the rebuild. The generated working source lives at
`workdir/projects/apex-gendev-ecosystem/`. Read the specification and parent
skill before making changes. Preserve application 100 and its document data.

## Build, import, and verify

- Generate from the SQLcl starter, specification, and tracked assets. To check
  a fresh candidate without replacing local source, use
  `apex_generate_application.py --validate-only`. If existing source fails
  the contract, report the mismatch and reconcile the source, rather than
  overwriting it or resetting the database.
- Preserve required component types, templates, and slots. The native
  `Vector-Search` configuration uses the direct view `KNOWLEDGE_SEARCH`.
  Report any unsupported requirement and the exact tool error.
- Begin the app phase only when the runtime and Granite are ready. Prepare
  `LOCAL_GRANITE` with [the service helper](apex_prepare_local_ai_service.py).
  Reuse a compatible service or import the workspace service with the app via
  SQLcl. Verify the catalog entry, app/agent assignments and a live call.
  A model endpoint probe does not count as an APEX Test Connection.
- Import as `GENDEV` into `GENDEV`. Stop if app ID 100 belongs to another app.
  Compare source and installed metadata with the specification. Use the
  prescribed verifier, and keep functional and visual results separate.

The installer selects `--installation-check`: real automated failures still
stop installation, and successful readiness checks make the playground
available. Full acceptance remains pending. The default verifier still
reports partial metadata coverage and missing browser interactions on pages
3 and 7. The backend PDF/agent checks and native search probe do not replace
those interactions. Do not report full acceptance or promote an export based
on readiness.

The automated verifier calls [read-only metadata SQL](apex_verify_installed_metadata.sql),
the [PDF backend probe](apex_probe_pdf_pipeline.sql), and the
[RAG backend probe](apex_probe_agent_retrieval.sql). Keep database checks
in SQL and use Python to prepare fixtures and coordinate the checks.

For a fresh install, build missing source from the specification and tracked image
assets, and use `skills/apex-gen-dev-ecosystem/db/apex_supporting_objects.sql` for its Supporting Objects
install script and fresh schema. Do not rely on an existing export. The separate
ONNX model is `GENDEV.ALL_MINILM_L12_V2`. Preserve existing document and chunk
data. Use the historical files in `skills/apex-gen-dev-ecosystem/db/reference/` only as references for the
required sample data; do not run the old update-on-match seed against existing
user data or silently recreate retired `GD_*` objects. Reconcile the retained
examples and ORDS endpoint with the specified application schema.

## Manual acceptance

After automated readiness passes, ask the user to check the current
deployment in their browser. Use an isolated demo database for the upload and
chunking exercise. Record the app ID and deployment or revision, date, and
pass/fail result for each check. Keep credentials and document text out of logs.

| Check | Action and expected result |
| --- | --- |
| Sign-in and layout | Sign in as `GENDEV`. Check the login layout and that Home, Knowledge Sources, the PDF drawer, Vector Search, RAG Search, and ORDS RAG render and navigate correctly. |
| PDF upload, pages 2–3 | Upload a small text-based PDF with a unique title and phrase. Verify the stored file and SHA-256 hash. Run **Chunk and vectorise** and confirm that this document has passages with embeddings. |
| Vector Search, page 6 | Search for the fixture phrase or a close paraphrase. Check that a rendered result refers to the test document. |
| Assistant, page 7 | Select **Start chatting** and submit a question that only the fixture passage answers. Check that the reply uses the retrieved fact. |
| ORDS RAG, page 8 | Submit the fixture question. Verify that the response includes the expected fact and shows the source title and distance separately. |

Clean up only the test fixture and follow the full installed-metadata review
in the [app specification](apex_application_spec.md#installation-and-acceptance).
Manual evidence documents what was checked; the default verifier has no
mechanism yet to consume it as a full acceptance result. Automated readiness
alone does not unlock the official export.

## Capture changes from APEX Builder

If the user supplies an APEXlang export of App 100, use it as the reference.
Read any accompanying SQL export to cross-check component settings. Keep
exports local and use the maintained build and import workflow for deployment.

To compare with the installed app, run the exporter with `--snapshot`. It
prints the path to a diagnostic snapshot under Git-ignored `workdir/projects/`.
Compare pages and shared components with the working source. Carry intended
changes into the specification and generator, then validate a fresh candidate
with `apex_generate_application.py --validate-only`. Remove the temporary
snapshot after comparison. Use the full verification workflow for installation
acceptance.

## APEXlang exports

From the repository root, run `bash skills/apex-gen-dev-ecosystem/apex/apex_export_application.sh`
after the installed app has passed verification. Each run writes the official
SQL export to a timestamped directory under `workdir/projects/sql_export/`.
The APEXlang export is staged and checked against the source contract before it
refreshes `workdir/projects/apex-gendev-ecosystem/` in place. Keep that directory
as the single local working source; do not retain a second APEXlang copy.
