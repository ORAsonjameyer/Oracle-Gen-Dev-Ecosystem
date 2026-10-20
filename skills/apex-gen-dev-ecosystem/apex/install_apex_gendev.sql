-- APEX GenDev Ecosystem application installer.
-- Maintainer-only host entry point from the repository root:
--   sql GENDEV@<service> @skills/apex-gen-dev-ecosystem/apex/install_apex_gendev.sql
-- The playground installer uses apex/install-apex-application.sh inside the
-- VS Code container, where the local workdir/projects source is mounted at
-- /opt/oracle/apex-source.
--
-- This imports the local APEXlang source in workdir/projects. Configure the selected
-- provider and its secret afterwards with configure_genai_service.sh.

whenever sqlerror exit sql.sqlcode
apex import -input "workdir/projects/apex-gendev-ecosystem"
