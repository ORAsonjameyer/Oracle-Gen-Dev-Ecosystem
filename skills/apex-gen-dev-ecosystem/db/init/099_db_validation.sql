-- Pre-import validation for app 101's separately installed embedding model.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
ALTER SESSION SET CONTAINER = FREEPDB1;
SET SERVEROUTPUT ON
DECLARE
  n NUMBER;
BEGIN
  SELECT COUNT(*) INTO n FROM all_mining_models
   WHERE owner = 'GENDEV' AND model_name = 'ALL_MINILM_L12_V2';
  IF n <> 1 THEN raise_application_error(-20001, 'GENDEV.ALL_MINILM_L12_V2 is missing'); END IF;
  dbms_output.put_line('ONNX_MODEL_READY');
END;
/
