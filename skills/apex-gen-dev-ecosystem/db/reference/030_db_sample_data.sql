-- APEX Gen Dev Ecosystem demo data
-- Uses MERGE statements so rerunning the script does not duplicate sample rows.
-- Knowledge chunks are embedded inside Oracle with the loaded ONNX model. No
-- external AI provider or API key is used.

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET DEFINE OFF
SET SERVEROUTPUT ON

ALTER SESSION SET CONTAINER = FREEPDB1;
ALTER SESSION SET CURRENT_SCHEMA = GENDEV;

MERGE INTO GD_DEPARTMENTS target
USING (
  SELECT 'DATA_AI' department_code, 'Data and AI' department_name,
         'Vector search, grounding, and enterprise knowledge.' description FROM DUAL
  UNION ALL
  SELECT 'APEX_DEV', 'APEX Development',
         'Low-code application development and delivery.' FROM DUAL
  UNION ALL
  SELECT 'GOVERNANCE', 'Governance',
         'Responsible use, review, and validation of generated applications.' FROM DUAL
) source
ON (target.DEPARTMENT_CODE = source.DEPARTMENT_CODE)
WHEN MATCHED THEN UPDATE SET
  target.DEPARTMENT_NAME = source.DEPARTMENT_NAME,
  target.DESCRIPTION = source.DESCRIPTION
WHEN NOT MATCHED THEN INSERT (
  DEPARTMENT_CODE, DEPARTMENT_NAME, DESCRIPTION
) VALUES (
  source.DEPARTMENT_CODE, source.DEPARTMENT_NAME, source.DESCRIPTION
);

MERGE INTO GD_CUSTOMERS target
USING (
  SELECT 'CUST-1001' customer_code, 'Acme Retail' customer_name,
         'acme@example.test' email, 'RETAIL' segment, 'ACTIVE' status FROM DUAL
  UNION ALL
  SELECT 'CUST-1002', 'Northwind Health',
         'northwind@example.test', 'HEALTHCARE', 'ACTIVE' FROM DUAL
  UNION ALL
  SELECT 'CUST-1003', 'Summit Manufacturing',
         'summit@example.test', 'MANUFACTURING', 'ACTIVE' FROM DUAL
) source
ON (target.CUSTOMER_CODE = source.CUSTOMER_CODE)
WHEN MATCHED THEN UPDATE SET
  target.CUSTOMER_NAME = source.CUSTOMER_NAME,
  target.EMAIL = source.EMAIL,
  target.SEGMENT = source.SEGMENT,
  target.STATUS = source.STATUS
WHEN NOT MATCHED THEN INSERT (
  CUSTOMER_CODE, CUSTOMER_NAME, EMAIL, SEGMENT, STATUS
) VALUES (
  source.CUSTOMER_CODE, source.CUSTOMER_NAME, source.EMAIL, source.SEGMENT, source.STATUS
);

MERGE INTO GD_PRODUCTS target
USING (
  SELECT 'GENDEV-APEX' product_code, 'APEX Developer Playground' product_name,
         'LOW_CODE' category,
         'A guided local playground for Oracle APEX application development.' description,
         149 unit_price, 'ACTIVE' status FROM DUAL
  UNION ALL
  SELECT 'GENDEV-RAG', 'Grounded Knowledge Search',
         'AI_GROUNDING',
         'A database-backed retrieval foundation for grounded application features.',
         249, 'ACTIVE' FROM DUAL
  UNION ALL
  SELECT 'GENDEV-ORDS', 'ORDS Vector Gateway',
         'INTEGRATION',
         'An optional authenticated REST endpoint for vector retrieval.',
         99, 'ACTIVE' FROM DUAL
) source
ON (target.PRODUCT_CODE = source.PRODUCT_CODE)
WHEN MATCHED THEN UPDATE SET
  target.PRODUCT_NAME = source.PRODUCT_NAME,
  target.CATEGORY = source.CATEGORY,
  target.DESCRIPTION = source.DESCRIPTION,
  target.UNIT_PRICE = source.UNIT_PRICE,
  target.STATUS = source.STATUS
WHEN NOT MATCHED THEN INSERT (
  PRODUCT_CODE, PRODUCT_NAME, CATEGORY, DESCRIPTION, UNIT_PRICE, STATUS
) VALUES (
  source.PRODUCT_CODE, source.PRODUCT_NAME, source.CATEGORY, source.DESCRIPTION,
  source.UNIT_PRICE, source.STATUS
);

MERGE INTO GD_ORDERS target
USING (
  SELECT 'ORD-10001' order_number, c.CUSTOMER_ID customer_id,
         DATE '2026-01-15' order_date, 'DELIVERED' status, 0 total_amount
    FROM GD_CUSTOMERS c
   WHERE c.CUSTOMER_CODE = 'CUST-1001'
  UNION ALL
  SELECT 'ORD-10002', c.CUSTOMER_ID, DATE '2026-02-03', 'CONFIRMED', 0
    FROM GD_CUSTOMERS c
   WHERE c.CUSTOMER_CODE = 'CUST-1002'
  UNION ALL
  SELECT 'ORD-10003', c.CUSTOMER_ID, DATE '2026-02-20', 'NEW', 0
    FROM GD_CUSTOMERS c
   WHERE c.CUSTOMER_CODE = 'CUST-1003'
) source
ON (target.ORDER_NUMBER = source.ORDER_NUMBER)
WHEN MATCHED THEN UPDATE SET
  target.CUSTOMER_ID = source.CUSTOMER_ID,
  target.ORDER_DATE = source.ORDER_DATE,
  target.STATUS = source.STATUS,
  target.TOTAL_AMOUNT = source.TOTAL_AMOUNT
WHEN NOT MATCHED THEN INSERT (
  ORDER_NUMBER, CUSTOMER_ID, ORDER_DATE, STATUS, TOTAL_AMOUNT
) VALUES (
  source.ORDER_NUMBER, source.CUSTOMER_ID, source.ORDER_DATE, source.STATUS, source.TOTAL_AMOUNT
);

MERGE INTO GD_ORDER_ITEMS target
USING (
  SELECT o.ORDER_ID order_id, p.PRODUCT_ID product_id, 1 quantity, 149 unit_price
    FROM GD_ORDERS o
    CROSS JOIN GD_PRODUCTS p
   WHERE o.ORDER_NUMBER = 'ORD-10001'
     AND p.PRODUCT_CODE = 'GENDEV-APEX'
  UNION ALL
  SELECT o.ORDER_ID, p.PRODUCT_ID, 1, 249
    FROM GD_ORDERS o
    CROSS JOIN GD_PRODUCTS p
   WHERE o.ORDER_NUMBER = 'ORD-10002'
     AND p.PRODUCT_CODE = 'GENDEV-RAG'
  UNION ALL
  SELECT o.ORDER_ID, p.PRODUCT_ID, 1, 99
    FROM GD_ORDERS o
    CROSS JOIN GD_PRODUCTS p
   WHERE o.ORDER_NUMBER = 'ORD-10003'
     AND p.PRODUCT_CODE = 'GENDEV-ORDS'
) source
ON (target.ORDER_ID = source.ORDER_ID AND target.PRODUCT_ID = source.PRODUCT_ID)
WHEN MATCHED THEN UPDATE SET
  target.QUANTITY = source.QUANTITY,
  target.UNIT_PRICE = source.UNIT_PRICE
WHEN NOT MATCHED THEN INSERT (
  ORDER_ID, PRODUCT_ID, QUANTITY, UNIT_PRICE
) VALUES (
  source.ORDER_ID, source.PRODUCT_ID, source.QUANTITY, source.UNIT_PRICE
);

MERGE INTO GD_KNOWLEDGE_SOURCES target
USING (
  SELECT 'APEX_DOCS' source_key, 'DOCUMENTATION' source_type,
         'https://apex.oracle.com/' source_uri,
         'APEX Developer Playground' title, 'ACTIVE' status FROM DUAL
  UNION ALL
  SELECT 'ORDS_GUIDE', 'DOCUMENTATION', 'https://www.oracle.com/database/ords/',
         'ORDS Vector Gateway', 'ACTIVE' FROM DUAL
  UNION ALL
  SELECT 'INTERNAL_POLICY', 'CURATED_KNOWLEDGE', 'local://gendev/governance',
         'Enterprise Knowledge Governance', 'ACTIVE' FROM DUAL
) source
ON (target.SOURCE_KEY = source.SOURCE_KEY)
WHEN MATCHED THEN UPDATE SET
  target.SOURCE_TYPE = source.SOURCE_TYPE,
  target.SOURCE_URI = source.SOURCE_URI,
  target.TITLE = source.TITLE,
  target.STATUS = source.STATUS
WHEN NOT MATCHED THEN INSERT (
  SOURCE_KEY, SOURCE_TYPE, SOURCE_URI, TITLE, STATUS
) VALUES (
  source.SOURCE_KEY, source.SOURCE_TYPE, source.SOURCE_URI, source.TITLE, source.STATUS
);

MERGE INTO GD_KNOWLEDGE_DOCUMENTS target
USING (
  SELECT s.SOURCE_ID source_id, 'APEX-PLAYGROUND' document_key,
         'APEX Gen Dev Playground' title, 'APEX' domain, '1.0' version,
         TO_CLOB('The playground combines Oracle AI Database 26ai Free, ORDS, APEX 26.2, and browser-based development tools in a local Compose workflow.') content
    FROM GD_KNOWLEDGE_SOURCES s WHERE s.SOURCE_KEY = 'APEX_DOCS'
  UNION ALL
  SELECT s.SOURCE_ID, 'GROUNDED-APP-DEVELOPMENT',
         'Grounded Application Development', 'GENDEV', '1.0',
         TO_CLOB('Grounded application development connects an application to trusted enterprise knowledge before generated content is reviewed and validated.')
    FROM GD_KNOWLEDGE_SOURCES s WHERE s.SOURCE_KEY = 'APEX_DOCS'
  UNION ALL
  SELECT s.SOURCE_ID, 'ORDS-VECTOR-GATEWAY',
         'ORDS Vector Gateway', 'ORDS', '1.0',
         TO_CLOB('ORDS can expose a controlled retrieval endpoint so an application can ask the database for the most relevant knowledge chunks.')
    FROM GD_KNOWLEDGE_SOURCES s WHERE s.SOURCE_KEY = 'ORDS_GUIDE'
  UNION ALL
  SELECT s.SOURCE_ID, 'ENTERPRISE-KNOWLEDGE-GOVERNANCE',
         'Enterprise Knowledge Governance', 'GOVERNANCE', '1.0',
         TO_CLOB('Enterprise knowledge features need ownership, source traceability, review, and validation so that generated application behavior remains explainable.')
    FROM GD_KNOWLEDGE_SOURCES s WHERE s.SOURCE_KEY = 'INTERNAL_POLICY'
) source
ON (target.DOCUMENT_KEY = source.DOCUMENT_KEY)
WHEN MATCHED THEN UPDATE SET
  target.SOURCE_ID = source.SOURCE_ID,
  target.TITLE = source.TITLE,
  target.DOMAIN = source.DOMAIN,
  target.VERSION = source.VERSION,
  target.CONTENT = source.CONTENT,
  target.UPDATED_AT = SYSTIMESTAMP
WHEN NOT MATCHED THEN INSERT (
  SOURCE_ID, DOCUMENT_KEY, TITLE, DOMAIN, VERSION, CONTENT
) VALUES (
  source.SOURCE_ID, source.DOCUMENT_KEY, source.TITLE, source.DOMAIN,
  source.VERSION, source.CONTENT
);

MERGE INTO GD_KNOWLEDGE_CHUNKS target
USING (
  SELECT d.DOCUMENT_ID document_id, 1 chunk_no,
         'Runtime foundation' section_title,
         q'~The developer playground starts with Oracle AI Database 26ai Free, ORDS, APEX 26.2, and Podman Compose. The core database and ORDS services are verified before the browser-based VS Code service starts; application creation follows after the environment is ready.~' chunk_text,
         'local://gendev/apex-playground' source_uri,
         DBMS_VECTOR_CHAIN.UTL_TO_EMBEDDING(
           q'~The developer playground starts with Oracle AI Database 26ai Free, ORDS, APEX 26.2, and Podman Compose. The core database and ORDS services are verified before the browser-based VS Code service starts; application creation follows after the environment is ready.~',
           JSON('{"provider":"database","model":"GENDEV.ALL_MINILM_L12_V2"}')
         ) embedding
    FROM GD_KNOWLEDGE_DOCUMENTS d WHERE d.DOCUMENT_KEY = 'APEX-PLAYGROUND'
  UNION ALL
  SELECT d.DOCUMENT_ID, 2,
         'Developer workflow',
         q'~The workspace is designed for both low-code users and experienced developers. Configuration is kept in local environment files, downloaded packages stay outside version control, and each installation run is logged.~',
         'local://gendev/apex-playground',
         DBMS_VECTOR_CHAIN.UTL_TO_EMBEDDING(
           q'~The workspace is designed for both low-code users and experienced developers. Configuration is kept in local environment files, downloaded packages stay outside version control, and each installation run is logged.~',
           JSON('{"provider":"database","model":"GENDEV.ALL_MINILM_L12_V2"}')
         )
    FROM GD_KNOWLEDGE_DOCUMENTS d WHERE d.DOCUMENT_KEY = 'APEX-PLAYGROUND'
  UNION ALL
  SELECT d.DOCUMENT_ID, 1,
         'Grounded context',
         q'~A grounded application uses a trusted knowledge path: source documents are stored, split into chunks, represented by vectors, and retrieved by similarity before an application feature uses the result.~',
         'local://gendev/grounded-app-development',
         DBMS_VECTOR_CHAIN.UTL_TO_EMBEDDING(
           q'~A grounded application uses a trusted knowledge path: source documents are stored, split into chunks, represented by vectors, and retrieved by similarity before an application feature uses the result.~',
           JSON('{"provider":"database","model":"GENDEV.ALL_MINILM_L12_V2"}')
         )
    FROM GD_KNOWLEDGE_DOCUMENTS d WHERE d.DOCUMENT_KEY = 'GROUNDED-APP-DEVELOPMENT'
  UNION ALL
  SELECT d.DOCUMENT_ID, 2,
         'Review and validation',
         q'~Generated application output should be reviewed and validated. The retrieval result should keep a source title, document title, section, and distance so the user can understand why a chunk was selected.~',
         'local://gendev/grounded-app-development',
         DBMS_VECTOR_CHAIN.UTL_TO_EMBEDDING(
           q'~Generated application output should be reviewed and validated. The retrieval result should keep a source title, document title, section, and distance so the user can understand why a chunk was selected.~',
           JSON('{"provider":"database","model":"GENDEV.ALL_MINILM_L12_V2"}')
         )
    FROM GD_KNOWLEDGE_DOCUMENTS d WHERE d.DOCUMENT_KEY = 'GROUNDED-APP-DEVELOPMENT'
  UNION ALL
  SELECT d.DOCUMENT_ID, 1,
         'Authenticated retrieval',
         q'~The optional ORDS vector gateway exposes a small authenticated GET endpoint. It accepts a text query, creates an embedding inside Oracle, and returns the nearest knowledge chunks as a JSON collection.~',
         'local://gendev/ords-vector-gateway',
         DBMS_VECTOR_CHAIN.UTL_TO_EMBEDDING(
           q'~The optional ORDS vector gateway exposes a small authenticated GET endpoint. It accepts a text query, creates an embedding inside Oracle, and returns the nearest knowledge chunks as a JSON collection.~',
           JSON('{"provider":"database","model":"GENDEV.ALL_MINILM_L12_V2"}')
         )
    FROM GD_KNOWLEDGE_DOCUMENTS d WHERE d.DOCUMENT_KEY = 'ORDS-VECTOR-GATEWAY'
  UNION ALL
  SELECT d.DOCUMENT_ID, 2,
         'Application integration',
         q'~The database performs retrieval while the application decides how to present the context or connect it to a text-generation provider. The demo keeps those responsibilities separate and does not require an API key for embeddings.~',
         'local://gendev/ords-vector-gateway',
         DBMS_VECTOR_CHAIN.UTL_TO_EMBEDDING(
           q'~The database performs retrieval while the application decides how to present the context or connect it to a text-generation provider. The demo keeps those responsibilities separate and does not require an API key for embeddings.~',
           JSON('{"provider":"database","model":"GENDEV.ALL_MINILM_L12_V2"}')
         )
    FROM GD_KNOWLEDGE_DOCUMENTS d WHERE d.DOCUMENT_KEY = 'ORDS-VECTOR-GATEWAY'
  UNION ALL
  SELECT d.DOCUMENT_ID, 1,
         'Source traceability',
         q'~Enterprise knowledge is useful only when its source, owner, status, and version can be traced. The sample model keeps source and document records separate from chunks so later ingestion jobs can be added safely.~',
         'local://gendev/enterprise-knowledge-governance',
         DBMS_VECTOR_CHAIN.UTL_TO_EMBEDDING(
           q'~Enterprise knowledge is useful only when its source, owner, status, and version can be traced. The sample model keeps source and document records separate from chunks so later ingestion jobs can be added safely.~',
           JSON('{"provider":"database","model":"GENDEV.ALL_MINILM_L12_V2"}')
         )
    FROM GD_KNOWLEDGE_DOCUMENTS d WHERE d.DOCUMENT_KEY = 'ENTERPRISE-KNOWLEDGE-GOVERNANCE'
  UNION ALL
  SELECT d.DOCUMENT_ID, 2,
         'Safe evolution',
         q'~Schema and seed scripts use natural keys and MERGE operations. This makes the sample data repeatable while avoiding destructive resets of an existing database volume.~',
         'local://gendev/enterprise-knowledge-governance',
         DBMS_VECTOR_CHAIN.UTL_TO_EMBEDDING(
           q'~Schema and seed scripts use natural keys and MERGE operations. This makes the sample data repeatable while avoiding destructive resets of an existing database volume.~',
           JSON('{"provider":"database","model":"GENDEV.ALL_MINILM_L12_V2"}')
         )
    FROM GD_KNOWLEDGE_DOCUMENTS d WHERE d.DOCUMENT_KEY = 'ENTERPRISE-KNOWLEDGE-GOVERNANCE'
) source
ON (target.DOCUMENT_ID = source.DOCUMENT_ID AND target.CHUNK_NO = source.CHUNK_NO)
WHEN MATCHED THEN UPDATE SET
  target.SECTION_TITLE = source.SECTION_TITLE,
  target.CHUNK_TEXT = source.CHUNK_TEXT,
  target.SOURCE_URI = source.SOURCE_URI,
  target.EMBEDDING = source.EMBEDDING
WHEN NOT MATCHED THEN INSERT (
  DOCUMENT_ID, CHUNK_NO, SECTION_TITLE, CHUNK_TEXT, SOURCE_URI, EMBEDDING
) VALUES (
  source.DOCUMENT_ID, source.CHUNK_NO, source.SECTION_TITLE, source.CHUNK_TEXT,
  source.SOURCE_URI, source.EMBEDDING
);

UPDATE GD_ORDERS o
   SET o.TOTAL_AMOUNT = (
     SELECT NVL(SUM(i.QUANTITY * i.UNIT_PRICE), 0)
       FROM GD_ORDER_ITEMS i
      WHERE i.ORDER_ID = o.ORDER_ID
   );

COMMIT;
PROMPT Demo data and in-database ONNX embeddings are ready.
