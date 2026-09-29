-- APEX GenDev Ecosystem application installer.
-- Run this from SQLcl while connected to the target APEX parsing schema:
--   sql GENDEV@<service> @skills/apex-gen-dev-ecosystem/apex/install_apex_gendev.sql
--
-- This imports the version-controlled APEXlang source. Configure the selected
-- provider and its secret afterwards with configure_genai_service.sh.

whenever sqlerror exit sql.sqlcode
apex import -input "skills/apex-gen-dev-ecosystem/apex/APEXlang_export"
