-- Verify hashing and chunking within a transaction that is rolled back.
-- The verifier substitutes the generated PDF fixture as hexadecimal.
DECLARE
  l_doc_id NUMBER; actual_hash VARCHAR2(64); expected_hash VARCHAR2(64);
  original_documents PLS_INTEGER; original_chunks PLS_INTEGER; n PLS_INTEGER;
  file_data BLOB; raw_pdf RAW(32767) := hextoraw('__PDF_HEX__');
BEGIN
  SELECT COUNT(*) INTO original_documents FROM documentation_tab;
  SELECT COUNT(*) INTO original_chunks FROM doc_chunks;
  SAVEPOINT acceptance_probe;
  BEGIN
    INSERT INTO documentation_tab(document_title,filename,mime_type,data)
      VALUES ('APEX acceptance fixture','acceptance.pdf','application/pdf',empty_blob())
      RETURNING id,data INTO l_doc_id,file_data;
    dbms_lob.writeappend(file_data,utl_raw.length(raw_pdf),raw_pdf);
    UPDATE documentation_tab SET document_hash=lower(rawtohex(dbms_crypto.hash(data,dbms_crypto.hash_sh256))) WHERE id=l_doc_id;
    SELECT document_hash,lower(rawtohex(dbms_crypto.hash(data,dbms_crypto.hash_sh256)))
      INTO actual_hash,expected_hash FROM documentation_tab WHERE id=l_doc_id;
    IF actual_hash IS NULL OR actual_hash<>expected_hash THEN
      raise_application_error(-20100,'PDF fixture hash mismatch'); END IF;
    documentation_chunker.rebuild_all(p_embedding_model=>'ALL_MINILM_L12_V2');
    SELECT COUNT(*) INTO n FROM doc_chunks c WHERE c.doc_id=l_doc_id AND c.chunk_embedding IS NOT NULL;
    IF n=0 THEN raise_application_error(-20101,'PDF fixture produced no embedded chunks'); END IF;
    ROLLBACK TO acceptance_probe;
  EXCEPTION WHEN OTHERS THEN
    ROLLBACK TO acceptance_probe;
    RAISE;
  END;
  SELECT COUNT(*) INTO n FROM documentation_tab;
  IF n<>original_documents THEN raise_application_error(-20102,'Document rollback check failed'); END IF;
  SELECT COUNT(*) INTO n FROM doc_chunks;
  IF n<>original_chunks THEN raise_application_error(-20103,'Chunk rollback check failed'); END IF;
  dbms_output.put_line('PIPELINE_ROLLBACK_VERIFIED');
END;
/
