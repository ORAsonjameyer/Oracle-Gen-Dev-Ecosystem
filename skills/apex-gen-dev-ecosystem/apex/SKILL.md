---
name: apex-gen-dev-app
description: Maintain and verify the canonical APEX GenDev Ecosystem application.
---

# APEX GenDev application

The canonical source is `workdir/projects/apex-gendev-ecosystem/`. Read
[the specification](apex_application_spec.md) and the parent skill before
working on it. Preserve application 101 and its document data. The local source
is authoritative for the intended name and alias.

The generator can author a candidate from a SQLcl starter and tracked resources.
The installer, importer, and remaining verification gates still require migration
before installation, import, export, or claims of conformance. Do not bypass their failed checks. The installation entry point
currently stops before making changes. Use the prescribed scripts after correcting
them; verify source and installed metadata against the specification and report
functional and visual checks separately.

For a fresh install, build missing source from the specification and tracked image
assets, and use `../db/apex_supporting_objects.sql` for its Supporting Objects
install script and fresh schema. Do not rely on an existing export. The separate
ONNX model is `GENDEV.ALL_MINILM_L12_V2`. Preserve existing document and chunk
data. Do not create retired `GD_*` objects.
