---
name: apex-gen-dev-ecosystem
description: Install, operate, or maintain this repository's local APEX GenDev Playground with Compose, Oracle Database, ORDS, SQLcl, and local Granite.
metadata:
  short-description: Operate the APEX Gen Dev Ecosystem
---

# APEX GenDev Ecosystem

Use only this skill, the repository references below, and the maintained
scripts for setup, operation, and App 100.

| Task | Read first | Entry points |
| --- | --- | --- |
| Install, diagnose, or reset | [Install and operate](references/install-and-operate.md) | [Installer](env/env_install_playground.sh), [Compose wrapper](env/env_run_compose.sh), [reset](env/env_reset_playground.sh) |
| Generate, validate, import, or export App 100 | [APEX skill](apex/SKILL.md) and [app specification](apex/apex_application_spec.md) | [Generator](apex/apex_generate_application.py), [validator](apex/apex_validate_application.sh), [importer](apex/apex_import_application.sh), [exporter](apex/apex_export_application.sh) |
| Change the database, examples, or ORDS | [Database skill](db/SKILL.md) | [Database scripts](db/) |
| Change Compose, packages, or docs | [Maintain the playground](references/maintain-playground.md) | [Compose](../../compose.yml), [environment settings](../../env.playground), [README](../../README.md) |

## Rules for every workflow

- Scope runtime actions to this repository's services in the existing active
  Podman or Docker environment. Use `skills/apex-gen-dev-ecosystem/env/env_run_compose.sh` with the project
  Compose file and `env.playground` at the repository root. Ignore `.env`. Never
  inspect or change unrelated resources, Podman machines, or global settings.
- Keep downloads, logs, and generated files under Git-ignored `workdir/`.
  Preserve existing files, credentials, and volumes. Use an unused local path
  for a safe collision. Stop if resolving a conflict would replace user data.
  Reset is a separate, explicitly requested workflow.
- Use the SQLcl bundled in the VS Code container. Do not automate App Builder,
  edit internal APEX metadata, or bypass a failed check.
- The single local App 100 source is `workdir/projects/apex-gendev-ecosystem/`.
  The generator reproduces it when missing. A Git pull does not update it.
  Check existing source against the specification before importing into
  `GENDEV`; preserve it and report any mismatch.
- Keep logs local and redacted. Report source validation, import, installed
  metadata, functional checks, and visual acceptance separately.

## When asked to install

`Please install APEX Gen Dev without Cloning` starts the
[no-clone workflow](references/install-and-operate.md#install-without-cloning).
Put the Compose files in a new installation folder under `/tmp/GenDev/`.
Fetch the setup helpers and inputs into a separate temporary folder outside
the installation and run the installer against the installation path.

`Please install APEX Gen Dev` is a complete installation request. Read the
[operations reference](references/install-and-operate.md), then run from the
repository root:

```sh
sh skills/apex-gen-dev-ecosystem/env/env_install_playground.sh
```

The installer starts and verifies Database → ORDS/APEX → VS Code/SQLcl →
local Granite. Once all four are ready, it provisions the workspace and
builds the application data model and App 100 inside the playground.

Show progress and report the exact stage and reason if installation stops.
The installer reports **Ready for local use** after the automated checks.
[Full acceptance and export](apex/apex_application_spec.md#installation-and-acceptance)
remain separate.

## When asked to reset

`Please reset APEX Gen Dev` starts the [reset workflow](references/install-and-operate.md#reset).
Locate the existing installation first. For a no-clone setup, the agent can
find it under `/tmp/GenDev/` and fetch the reset helpers again using the source
revision recorded during setup.
