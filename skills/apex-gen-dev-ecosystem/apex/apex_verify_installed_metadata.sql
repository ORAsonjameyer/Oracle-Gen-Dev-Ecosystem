-- Read-only checks against public APEX and GENDEV metadata.
-- The verifier substitutes the configured Granite model before handing this to SQLcl.
DECLARE
 n NUMBER;
 PROCEDURE expect(value NUMBER, wanted NUMBER, label VARCHAR2) IS
 BEGIN
  DBMS_OUTPUT.PUT_LINE(CASE WHEN value=wanted THEN 'PASS' ELSE 'FAIL' END||' | '||label||' | observed='||value||' expected='||wanted);
  IF value<>wanted THEN RAISE_APPLICATION_ERROR(-20040,'Application contract mismatch: '||label); END IF;
 END;
BEGIN
  SELECT COUNT(*) INTO n
  FROM apex_applications
  WHERE application_id=100
    AND workspace='GENDEV'
    AND owner='GENDEV'
    AND application_name='APEX GenDev Ecosystem'
    AND alias='APEX-GENDEV-ECOSYSTEM'
    AND debugging='Allowed'
    AND global_page_id=0;
  expect(n, 1, 'application identity');

  SELECT COUNT(*) INTO n
  FROM apex_application_pages
  WHERE application_id=100
    AND page_id IN (0,1,2,3,6,7,8,9999);
  expect(n, 8, 'application pages');

  SELECT COUNT(*) INTO n
  FROM apex_application_page_regions
  WHERE application_id=100
    AND page_id=1
    AND region_static_id='about-app'
    AND INSTR(region_source,'Sample documents are already prepared')>0;
  expect(n, 1, 'beginner introduction on page 1');

  SELECT COUNT(*) INTO n
  FROM apex_application_page_regions
  WHERE application_id=100
    AND page_id=2
    AND region_static_id='about-this-page'
    AND INSTR(region_source,'split the documents into passages')>0;
  expect(n, 1, 'beginner introduction on page 2');

  SELECT COUNT(*) INTO n
  FROM apex_application_page_regions
  WHERE application_id=100
    AND page_id=3
    AND region_static_id='document-upload-guide'
    AND INSTR(region_source,'Give the document a title')>0;
  expect(n, 1, 'beginner introduction on page 3');

  SELECT COUNT(*) INTO n
  FROM apex_application_page_regions
  WHERE application_id=100
    AND page_id=6
    AND region_static_id='vector-search-guide'
    AND INSTR(region_source,'finds passages by meaning')>0;
  expect(n, 1, 'beginner introduction on page 6');

  SELECT COUNT(*) INTO n
  FROM apex_application_page_regions
  WHERE application_id=100
    AND page_id=7
    AND region_static_id='rag-introduction'
    AND INSTR(region_source,'uses them to draft an answer')>0;
  expect(n, 1, 'beginner introduction on page 7');

  SELECT COUNT(*) INTO n
  FROM apex_application_page_regions
  WHERE application_id=100
    AND page_id=8
    AND region_static_id='ords-rag-overview'
    AND INSTR(region_source,'ORDS is the service that retrieves')>0;
  expect(n, 1, 'beginner introduction on page 8');

  SELECT COUNT(*) INTO n
  FROM apex_application_page_regions
  WHERE application_id=100
    AND page_id=9999
    AND region_static_id='login-guide'
    AND INSTR(region_source,'from your setup guide')>0;
  expect(n, 1, 'beginner introduction on page 9999');

  SELECT COUNT(*) INTO n
  FROM apex_application_pages
  WHERE application_id=100
    AND ((page_id=2
    AND page_alias='KNOWLEDGE-SOURCES')
    OR (page_id=3
    AND page_alias='INSERT-KNOWLEDGE-DOCUMENT')
    OR (page_id=6
    AND page_alias='VECTOR-SEARCH')
    OR (page_id=7
    AND page_alias='RAG-SEARCH')
    OR (page_id=8
    AND page_alias='ORDS-RAG'));
  expect(n, 5, 'page aliases');

  SELECT COUNT(*) INTO n
  FROM apex_application_list_entries
  WHERE application_id=100
    AND list_name='Navigation Menu'
    AND ((display_sequence=10
    AND entry_text='Home')
    OR (display_sequence=20
    AND entry_text='Knowledge Sources')
    OR (display_sequence=30
    AND entry_text='Vector Search')
    OR (display_sequence=40
    AND entry_text='RAG Search')
    OR (display_sequence=50
    AND entry_text='ORDS RAG'));
  expect(n, 5, 'navigation entries');

  SELECT COUNT(*) INTO n
  FROM apex_application_page_items
  WHERE application_id=100
    AND page_id=6
    AND item_name='P6_SEARCH';
  expect(n, 1, 'search page item');

  SELECT COUNT(*) INTO n
  FROM apex_appl_search_configs
  WHERE application_id=100
    AND label='Vector-Search'
    AND search_type_code='VECTOR'
    AND query_type_code='TABLE'
    AND table_name='KNOWLEDGE_SEARCH'
    AND vector_provider_name='LOCAL_ONNX_EMBEDDINGS'
    AND pk1_column_name='CHUNK_ID'
    AND title_column_name='DOCUMENT_TITLE'
    AND description_column_name='CHUNK_DATA'
    AND return_max_results=10;
  expect(n, 1, 'vector search configuration');

  SELECT COUNT(*) INTO n
  FROM apex_application_page_regions
  WHERE application_id=100
    AND ((page_id=2
    AND region_static_id='knowledge-sources')
    OR (page_id=3
    AND region_static_id='insert-knowledge-document'
    AND source_type_code='NATIVE_FORM')
    OR (page_id=6
    AND region_static_id='search-results'
    AND source_type_code='NATIVE_SEARCH_REGION')
    OR (page_id=7
    AND region_static_id='rag-chat'));
  expect(n, 4, 'report, form, native search and RAG regions');

  SELECT COUNT(*) INTO n
  FROM apex_application_page_items
  WHERE application_id=100
    AND page_id=3
    AND item_name IN ('P3_ID','P3_DOCUMENT_TITLE','P3_DOCUMENT_HASH','P3_FILENAME','P3_MIME_TYPE','P3_UPDATED_AT','P3_DATA');
  expect(n, 7, 'document form fields');

  SELECT COUNT(*) INTO n
  FROM apex_applications
  WHERE application_id=100
    AND ai_server_name='Local Granite Playground';
  expect(n, 1, 'application AI service');

  SELECT COUNT(*) INTO n
  FROM apex_application_page_items
  WHERE application_id=100
    AND page_id=8
    AND ((item_name='P8_QUESTION'
    AND display_as_code='NATIVE_TEXTAREA')
    OR (item_name IN ('P8_ANSWER','P8_SOURCES')
    AND display_as_code='NATIVE_DISPLAY_ONLY'));
  expect(n, 3, 'ORDS RAG page items');

  SELECT COUNT(*) INTO n
  FROM apex_application_page_proc
  WHERE application_id=100
    AND page_id=8
    AND process_name='Generate ORDS RAG Answer'
    AND process_type_code='PLSQL'
    AND INSTR(UPPER(process_source),'APEX_WEB_SERVICE.MAKE_REST_REQUEST')>0
    AND INSTR(UPPER(process_source),'ORDS_RAG')>0
    AND INSTR(UPPER(process_source),'APEX_AI.GENERATE')>0;
  expect(n, 1, 'ORDS RAG generation process');

  SELECT COUNT(*) INTO n
  FROM apex_appl_ai_agents a
  JOIN apex_workspace_ai_services s ON s.remote_server_id=a.remote_server_id
  WHERE a.application_id=100
    AND a.agent_static_id='rag-example'
    AND s.remote_server_static_id='LOCAL_GRANITE'
    AND s.base_url='http://llama:8080/v1'
    AND s.provider_type_code='GENERIC_OPENAI'
    AND s.provider_api_code='RESPONSES'
    AND s.model_name='__EXPECTED_GRANITE_MODEL__'
    AND s.is_default_for_new_apps='No';
  expect(n, 1, 'RAG agent and service');

  SELECT COUNT(*) INTO n
  FROM apex_appl_ai_agent_tools
  WHERE application_id=100
    AND agent_name='Knowledge Base Agent'
    AND tool_static_id='retrieval'
    AND tool_type_code='NATIVE_RETRIEVE_DATA'
    AND execution_point_code='ON_DEMAND';
  expect(n, 1, 'RAG retrieval tool');

  SELECT COUNT(*) INTO n
  FROM apex_appl_page_comp_da_acts
  WHERE application_id=100
    AND page_id=2
    AND action_code='NATIVE_EXECUTE_PLSQL_CODE'
    AND INSTR(UPPER(JSON_VALUE(attributes,'$.plsql_code')), 'DOCUMENTATION_CHUNKER.REBUILD_ALL')>0
    AND INSTR(UPPER(JSON_VALUE(attributes,'$.plsql_code')), 'ALL_MINILM_L12_V2')>0;
  expect(n, 1, 'document chunk action');

  SELECT COUNT(*) INTO n
  FROM apex_appl_page_comp_da_acts
  WHERE application_id=100
    AND page_id=7
    AND action_code='NATIVE_OPEN_AI_ASSISTANT'
    AND ai_agent_name='Knowledge Base Agent'
    AND JSON_VALUE(attributes,'$.display_as')='INLINE'
    AND JSON_VALUE(attributes,'$.container_selector')='.rag-chat-container';
  expect(n, 1, 'inline agent action');

  SELECT COUNT(*) INTO n
  FROM user_objects
  WHERE object_name IN ('DOCUMENTATION_TAB','DOC_CHUNKS','KNOWLEDGE_SEARCH','DOCUMENTATION_CHUNKER')
    AND object_type IN ('TABLE','VIEW','PACKAGE')
    AND status='VALID';
  expect(n, 4, 'supporting objects');

  SELECT COUNT(*) INTO n
  FROM user_mining_models
  WHERE model_name='ALL_MINILM_L12_V2';
  expect(n, 1, 'embedding model');

 DBMS_OUTPUT.PUT_LINE('APPLICATION_METADATA_PARTIAL_VERIFIED');
END;
/
