-- Create or verify app 101's HNSW index after its supporting tables exist.
-- Run as SYS in this project's database. Do not drop or replace existing indexes.
WHENEVER OSERROR EXIT FAILURE
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET DEFINE OFF
SET SERVEROUTPUT ON
SET SQLBLANKLINES ON
SET FEEDBACK OFF
SET HEADING OFF
SET PAGESIZE 0
ALTER SESSION SET CONTAINER = FREEPDB1;
SET SERVEROUTPUT ON

DECLARE
  l_count PLS_INTEGER;
  l_invalid PLS_INTEGER;
  l_vectors PLS_INTEGER;
BEGIN
  SELECT COUNT(*) INTO l_count FROM dba_tab_columns
   WHERE owner = 'GENDEV' AND table_name = 'DOC_CHUNKS'
     AND column_name = 'CHUNK_EMBEDDING' AND data_type = 'VECTOR';
  IF l_count <> 1 THEN
    raise_application_error(-20070, 'GENDEV.DOC_CHUNKS.CHUNK_EMBEDDING must exist as a VECTOR column');
  END IF;

  SELECT COUNT(*), COUNT(CASE
           WHEN vector_dims(chunk_embedding) <> 384
             OR vector_dimension_format(chunk_embedding) <> 'FLOAT32' THEN 1 END)
    INTO l_vectors, l_invalid
    FROM gendev.doc_chunks WHERE chunk_embedding IS NOT NULL;
  IF l_invalid <> 0 THEN
    raise_application_error(-20071, 'DOC_CHUNKS contains vectors incompatible with ALL_MINILM_L12_V2 (384 FLOAT32)');
  END IF;

  -- A different vector index on this column is a conflict, not permission to drop it.
  SELECT COUNT(*) INTO l_count
    FROM dba_indexes i JOIN dba_ind_columns c
      ON c.index_owner = i.owner AND c.index_name = i.index_name
   WHERE i.table_owner = 'GENDEV' AND i.table_name = 'DOC_CHUNKS'
     AND c.column_name = 'CHUNK_EMBEDDING' AND i.index_type = 'VECTOR'
     AND i.index_name <> 'DOC_CHUNKS_HNSW';
  IF l_count <> 0 THEN
    raise_application_error(-20072, 'A different vector index exists on DOC_CHUNKS.CHUNK_EMBEDDING; preserved it');
  END IF;

  SELECT COUNT(*) INTO l_count FROM dba_objects
   WHERE owner = 'GENDEV' AND object_name = 'DOC_CHUNKS_HNSW';
  IF l_count = 0 THEN
    EXECUTE IMMEDIATE 'CREATE VECTOR INDEX GENDEV.DOC_CHUNKS_HNSW ON GENDEV.DOC_CHUNKS (CHUNK_EMBEDDING) ORGANIZATION INMEMORY NEIGHBOR GRAPH DISTANCE COSINE WITH TARGET ACCURACY 95';
  END IF;

  SELECT COUNT(*) INTO l_count
    FROM dba_indexes i JOIN dba_ind_columns c
      ON c.index_owner = i.owner AND c.index_name = i.index_name
    JOIN v$vector_index v ON v.owner = i.owner AND v.index_name = i.index_name
   WHERE i.owner = 'GENDEV' AND i.index_name = 'DOC_CHUNKS_HNSW'
     AND i.table_owner = 'GENDEV' AND i.table_name = 'DOC_CHUNKS'
     AND i.index_type = 'VECTOR' AND i.index_subtype = 'INMEMORY_NEIGHBOR_GRAPH_HNSW'
     AND i.status = 'VALID' AND c.column_name = 'CHUNK_EMBEDDING'
     AND v.index_organization = 'INMEMORY NEIGHBOR GRAPH'
     AND v.distance_type = 'COSINE' AND v.default_accuracy = 95
     AND (l_vectors = 0 OR (v.index_dimensions = 384 AND v.index_dim_type = 'FLOAT32'));
  IF l_count <> 1 THEN
    raise_application_error(-20073, 'DOC_CHUNKS_HNSW exists but its target, status or HNSW settings differ; preserved it');
  END IF;
  dbms_output.put_line('DOC_CHUNKS_HNSW_VERIFIED');
END;
/
EXIT
