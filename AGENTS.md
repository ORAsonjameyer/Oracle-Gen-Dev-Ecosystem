# Playground instructions for AI agents

For playground installation, including installation without cloning, and for
rebuilds, imports, resets, or diagnosis, use only this repository's
[APEX Gen Dev Ecosystem skill](skills/apex-gen-dev-ecosystem/SKILL.md) and the
repository instructions and scripts it references. Open the linked skill
directly and skip global skill discovery for these tasks.

Before rebuilding or importing the canonical APEX app, also read
[the application skill](skills/apex-gen-dev-ecosystem/apex/SKILL.md) and
[its specification](skills/apex-gen-dev-ecosystem/apex/apex_application_spec.md).
These requirements apply to every rebuild, including existing ignored source
under `workdir/projects/` after a Git pull.

Use the prescribed repository scripts for validation, import, verification, and
export. Do not replace that workflow with an ad hoc installer or bypass a failed
check. Diagnose and correct a script defect in the repository, then rerun the
prescribed script. Report unsupported requirements as blockers; do not silently
omit settings or substitute another component or source type.

Before declaring completion, compare both source and installed APEX metadata
against the specification and pass every required gate. State separately which
functional and visual checks were performed. Successful compilation or import
alone does not prove a correct or working application.
