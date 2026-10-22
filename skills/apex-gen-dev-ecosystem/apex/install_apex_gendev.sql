-- APEX GenDev Ecosystem application installer.
-- Maintainer-only host entry point from the repository root:
--   sql GENDEV@<service> @skills/apex-gen-dev-ecosystem/apex/install_apex_gendev.sql
-- The playground installer uses apex/install-apex-application.sh inside the
-- VS Code container, where the local workdir/projects source is mounted at
-- /opt/oracle/apex-source.
--
-- This imports the local APEXlang source in workdir/projects. Generative AI
-- Services are separate workspace objects and must be configured in APEX
-- Workspace Utilities > Generative AI after import, if a provider is wanted.

whenever sqlerror exit sql.sqlcode
apex import -input "workdir/projects/apex-gendev-ecosystem"
