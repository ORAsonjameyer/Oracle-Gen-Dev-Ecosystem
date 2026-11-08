---
name: apex-gen-dev-app
description: Maintain and verify the canonical APEX GenDev Ecosystem application.
---

# APEX GenDev application

The canonical source is `workdir/projects/apex-gendev-ecosystem/`. Read
[the specification](apex_application_spec.md) and the parent skill before
working on it. Preserve application 100 and its document data. The local source
is authoritative for the intended name and alias.

The generator can author a candidate from a SQLcl starter and tracked resources.
The installer and remaining verification gates still require migration before
claims of conformance. Run the prescribed source and target checks before import;
preserve existing data and do not bypass failed checks. Do not claim completion
or export a verified app until source, installed metadata and required functional
checks pass. Report functional and visual checks separately.

For a fresh install, build missing source from the specification and tracked image
assets, and use `../db/apex_supporting_objects.sql` for its Supporting Objects
install script and fresh schema. Do not rely on an existing export. The separate
ONNX model is `GENDEV.ALL_MINILM_L12_V2`. Preserve existing document and chunk
data. Use the historical files in `../db/reference/` only as references for the
required sample data; do not run the old update-on-match seed against existing
user data or silently recreate retired `GD_*` objects. Reconcile the retained
examples and ORDS endpoint with the specified application schema.
