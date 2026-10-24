-- Read-only acceptance gate for the canonical Search Configuration.
WHENEVER OSERROR EXIT FAILURE
WHENEVER SQLERROR EXIT SQL.SQLCODE
SET DEFINE OFF
SET SERVEROUTPUT ON
SET FEEDBACK OFF

DECLARE
    l_count PLS_INTEGER;
BEGIN
    SELECT COUNT(*)
      INTO l_count
      FROM apex_appl_search_configs c
      JOIN apex_applications a ON a.application_id = c.application_id
     WHERE c.application_id = 100
       AND a.workspace = 'GENDEV'
       AND a.owner = 'GENDEV'
       AND c.label = 'Knowledge-Search'
       AND c.search_type_code = 'VECTOR'
       -- VECTOR has no explicit location selector; NULL means its local DB source.
       AND COALESCE(c.location_code, 'LOCAL') = 'LOCAL'
       AND c.query_type_code = 'TABLE'
       AND COALESCE(c.table_owner, a.owner) = 'GENDEV'
       AND c.table_name = 'GD_KNOWLEDGE_SEARCH_V'
       AND EXISTS (
           SELECT 1 FROM all_views v
            WHERE v.owner = 'GENDEV'
              AND v.view_name = 'GD_KNOWLEDGE_SEARCH_V');

    IF l_count <> 1 THEN
        raise_application_error(-20020,
            'Knowledge-Search must use Source Type Table with view GENDEV.GD_KNOWLEDGE_SEARCH_V. SQL Query is not permitted.');
    END IF;

    SELECT COUNT(*)
      INTO l_count
      FROM apex_appl_page_search_sources s
      JOIN apex_application_page_regions r ON r.region_id = s.region_id
     WHERE s.application_id = 100
       AND s.page_id = 2
       AND r.region_static_id = 'search-results'
       AND s.search_config_label = 'Knowledge-Search'
       AND s.use_as_initial_result = 'No'
       AND s.condition_type IS NULL
       AND s.build_option IS NULL;

    IF l_count <> 1 THEN
        raise_application_error(-20021,
            'Page 2 must reference Knowledge-Search with Use as Initial Result disabled and no source condition or build option.');
    END IF;

    SELECT COUNT(*) INTO l_count
      FROM apex_applications
     WHERE application_id = 100
       AND workspace = 'GENDEV'
       AND debugging = 'Allowed';

    IF l_count <> 1 THEN
        raise_application_error(-20022, 'Application 100 must allow debugging.');
    END IF;

    dbms_output.put_line('SEARCH_SOURCE_CONTRACT_VERIFIED');
END;
/
EXIT
