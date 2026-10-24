# APEXlang exports

The active APEXlang application source lives only in the Git-ignored `workdir/projects/apex-gendev-ecosystem/` directory. This document describes how to validate and export it; it does not contain an application copy.

Run `apex_export_application.sh` after the APEXlang application has been successfully imported and verified. Each run writes official SQL files to a new timestamped directory under `workdir/projects/sql_export/`. The APEXlang export is staged temporarily and then replaces the canonical source in place; no second persistent app copy is kept.

Keep the active `.apx` files only in `workdir/projects/apex-gendev-ecosystem/`. Never keep an additional APEXlang export artifact under `workdir/projects/`, `skills/`, or another repository source directory.
