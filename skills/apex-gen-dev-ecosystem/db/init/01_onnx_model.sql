-- APEX Gen Dev Ecosystem in-database ONNX embedding model
--
-- The model file is deliberately not stored in Git. The guided installer places
-- the public Oracle all-MiniLM-L12-v2 ONNX file in the ignored host directory
-- workdir/onnx, which is mounted into the database container at /opt/oracle/onnx.
--
-- Oracle's augmented model includes tokenization and post-processing, so SQL can
-- generate embeddings directly from text without an external API key.

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET DEFINE OFF
SET SERVEROUTPUT ON

ALTER SESSION SET CONTAINER = FREEPDB1;
ALTER SESSION SET CURRENT_SCHEMA = GENDEV;

DECLARE
  l_directory_exists PLS_INTEGER;
  l_directory_path   VARCHAR2(4000);
  l_model_exists PLS_INTEGER;
  l_file_exists BOOLEAN := FALSE;
  l_file_length NUMBER;
  l_block_size  NUMBER;
BEGIN
  SELECT COUNT(*)
    INTO l_directory_exists
    FROM ALL_DIRECTORIES
   WHERE DIRECTORY_NAME = 'GD_ONNX_DIR';

  IF l_directory_exists = 0 THEN
    EXECUTE IMMEDIATE 'CREATE DIRECTORY GD_ONNX_DIR AS ''/opt/oracle/onnx''';
  ELSE
    SELECT DIRECTORY_PATH
      INTO l_directory_path
      FROM ALL_DIRECTORIES
     WHERE DIRECTORY_NAME = 'GD_ONNX_DIR';

    IF l_directory_path <> '/opt/oracle/onnx' THEN
      RAISE_APPLICATION_ERROR(
        -20002,
        'GD_ONNX_DIR already points to ' || l_directory_path ||
        '; refusing to replace an existing directory definition.'
      );
    END IF;
  END IF;

  EXECUTE IMMEDIATE 'GRANT READ ON DIRECTORY GD_ONNX_DIR TO GENDEV';
  EXECUTE IMMEDIATE 'GRANT CREATE MINING MODEL TO GENDEV';
  EXECUTE IMMEDIATE 'GRANT EXECUTE ON DBMS_VECTOR TO GENDEV';
  EXECUTE IMMEDIATE 'GRANT EXECUTE ON DBMS_VECTOR_CHAIN TO GENDEV';

  UTL_FILE.FGETATTR(
    location    => 'GD_ONNX_DIR',
    filename    => 'all_MiniLM_L12_v2.onnx',
    fexists     => l_file_exists,
    file_length => l_file_length,
    block_size  => l_block_size
  );

  IF NOT l_file_exists OR l_file_length = 0 THEN
    RAISE_APPLICATION_ERROR(
      -20001,
      'Missing /opt/oracle/onnx/all_MiniLM_L12_v2.onnx. ' ||
      'Run the approved ONNX model download step before starting oraclefree.'
    );
  END IF;

  SELECT COUNT(*)
    INTO l_model_exists
    FROM ALL_MINING_MODELS
   WHERE OWNER = 'GENDEV'
     AND MODEL_NAME = 'ALL_MINILM_L12_V2';

  IF l_model_exists = 0 THEN
    DBMS_VECTOR.LOAD_ONNX_MODEL(
      directory  => 'GD_ONNX_DIR',
      file_name  => 'all_MiniLM_L12_v2.onnx',
      model_name => 'GENDEV.ALL_MINILM_L12_V2'
    );
    DBMS_OUTPUT.PUT_LINE('Loaded ONNX model GENDEV.ALL_MINILM_L12_V2');
  ELSE
    DBMS_OUTPUT.PUT_LINE('Kept existing ONNX model GENDEV.ALL_MINILM_L12_V2');
  END IF;
END;
/

PROMPT ONNX embedding model is ready for in-database vector generation.
