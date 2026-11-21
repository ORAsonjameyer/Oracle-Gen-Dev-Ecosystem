-- Optional ORDS retrieval endpoint for the APEX Gen Dev Ecosystem demo.
-- Run this file after ORDS is healthy, connected to FREEPDB1 as GENDEV.
-- The endpoint is authenticated by default. It creates query embeddings inside
-- Oracle and returns retrieved context; an application or later AI module
-- remains responsible for generation.

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET DEFINE OFF
SET SERVEROUTPUT ON

DECLARE
  l_roles    OWA.VC_ARR;
  l_patterns OWA.VC_ARR;
  l_modules  OWA.VC_ARR;
BEGIN
  ORDS.ENABLE_SCHEMA(
    p_enabled          => TRUE,
    p_schema           => 'GENDEV',
    p_url_mapping_type => 'BASE_PATH',
    p_url_mapping_pattern => 'gendev',
    p_auto_rest_auth   => TRUE
  );

  ORDS.DEFINE_MODULE(
    p_module_name    => 'gendev.rag',
    p_base_path      => '/v1/',
    p_items_per_page => 5,
    p_status         => 'PUBLISHED',
    p_comments       => 'Authenticated vector retrieval for the Gen Dev demo'
  );

  ORDS.DEFINE_TEMPLATE(
    p_module_name => 'gendev.rag',
    p_pattern     => 'knowledge/search/'
  );

  ORDS.DEFINE_HANDLER(
    p_module_name    => 'gendev.rag',
    p_pattern        => 'knowledge/search/',
    p_method         => 'GET',
    p_source_type    => ORDS.source_type_collection_feed,
    p_items_per_page => 5,
    p_comments       => 'Return the nearest demo knowledge chunks for a text query',
    p_source         => q'~
      SELECT
        CHUNK_ID,
        DOCUMENT_TITLE,
        CHUNK_DATA AS CHUNK_TEXT,
        VECTOR_DISTANCE(
          CHUNK_EMBEDDING,
          DBMS_VECTOR_CHAIN.UTL_TO_EMBEDDING(
            :q,
            JSON('{"provider":"database","model":"GENDEV.ALL_MINILM_L12_V2"}')
          ),
          COSINE
        ) AS DISTANCE
      FROM KNOWLEDGE_SEARCH
      ORDER BY DISTANCE
    ~'
  );

  ORDS.DEFINE_PARAMETER(
    p_module_name        => 'gendev.rag',
    p_pattern            => 'knowledge/search/',
    p_method             => 'GET',
    p_name               => 'query',
    p_bind_variable_name => 'q',
    p_source_type        => 'URI',
    p_param_type         => 'STRING',
    p_access_method      => 'IN',
    p_comments           => 'Text query embedded with the database-resident ONNX model'
  );

  ORDS.CREATE_ROLE(p_role_name => 'GENDEV_RAG_READER');
  l_roles(1) := 'GENDEV_RAG_READER';

  ORDS.DEFINE_PRIVILEGE(
    p_privilege_name => 'gendev.rag.read',
    p_roles          => l_roles,
    p_patterns       => l_patterns,
    p_modules        => l_modules,
    p_label          => 'GenDev RAG Read',
    p_description    => 'Authenticated access to GenDev vector retrieval',
    p_comments       => NULL
  );

  ORDS.SET_MODULE_PRIVILEGE(
    p_module_name    => 'gendev.rag',
    p_privilege_name => 'gendev.rag.read'
  );

  COMMIT;
END;
/

PROMPT ORDS endpoint ready: /ords/gendev/v1/knowledge/search/?query=vector%20search%20for%20APEX
