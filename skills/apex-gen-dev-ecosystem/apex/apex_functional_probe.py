"""Rollback-only database probe for the canonical app's document pipeline."""


def make_pdf():
    """Build a tiny standards-shaped PDF in memory without a downloaded fixture."""
    stream=b'BT /F1 18 Tf 72 720 Td (APEX playground acceptance fixture) Tj ET\n'
    objects=[
        b'<< /Type /Catalog /Pages 2 0 R >>',
        b'<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
        b'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>',
        b'<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
        b'<< /Length '+str(len(stream)).encode()+b' >>\nstream\n'+stream+b'endstream',
    ]
    data=bytearray(b'%PDF-1.4\n')
    offsets=[0]
    for number, body in enumerate(objects,1):
        offsets.append(len(data))
        data.extend(str(number).encode()+b' 0 obj\n'+body+b'\nendobj\n')
    xref=len(data)
    data.extend(b'xref\n0 '+str(len(offsets)).encode()+b'\n0000000000 65535 f \n')
    for offset in offsets[1:]: data.extend(f'{offset:010d} 00000 n \n'.encode())
    data.extend(b'trailer\n<< /Size '+str(len(offsets)).encode()+b' /Root 1 0 R >>\nstartxref\n'+str(xref).encode()+b'\n%%EOF\n')
    return bytes(data)


def pipeline_sql():
    pdf=make_pdf().hex().upper()
    return f"""
DECLARE
  l_doc_id NUMBER; actual_hash VARCHAR2(64); expected_hash VARCHAR2(64);
  original_documents PLS_INTEGER; original_chunks PLS_INTEGER; n PLS_INTEGER;
  file_data BLOB; raw_pdf RAW(32767) := hextoraw('{pdf}');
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
"""


def verify_pipeline(runtime):
    runtime.sql(pipeline_sql(), 'PIPELINE_ROLLBACK_VERIFIED')
    runtime.event('PDF_HASH_AND_CHUNK_ROLLBACK_VERIFIED')


def agent_sql():
    """Test retrieval with a unique committed fixture, removing only that fixture."""
    return """
DECLARE
  l_doc_id NUMBER; l_chunk_id NUMBER; l_token VARCHAR2(64);
  l_response CLOB; l_created BOOLEAN := FALSE; l_inserted BOOLEAN := FALSE;
  l_session_cleanup_failed BOOLEAN := FALSE;
  PROCEDURE clean_fixture IS
  BEGIN
    IF l_created THEN
      BEGIN apex_session.delete_session; EXCEPTION WHEN OTHERS THEN l_session_cleanup_failed := TRUE; END;
      l_created := FALSE;
    END IF;
    IF l_inserted THEN
      DELETE FROM doc_chunks WHERE doc_id=l_doc_id AND chunk_id=l_chunk_id;
      DELETE FROM documentation_tab WHERE id=l_doc_id AND document_title='APEX acceptance fixture';
      COMMIT;
      l_inserted := FALSE;
    END IF;
    IF l_session_cleanup_failed THEN raise_application_error(-20111,'APEX test session cleanup failed'); END IF;
  END;
BEGIN
  l_token := 'CODE' || dbms_random.string('U',16);
  SELECT LEAST(0,NVL(MIN(chunk_id),0))-1 INTO l_chunk_id FROM doc_chunks;
  INSERT INTO documentation_tab(document_title,filename,mime_type)
    VALUES ('APEX acceptance fixture','acceptance-fixture.txt','text/plain') RETURNING id INTO l_doc_id;
  INSERT INTO doc_chunks(doc_id,chunk_id,chunk_data,chunk_embedding)
    VALUES(l_doc_id,l_chunk_id,'The APEX acceptance fixture verification code is '||l_token,
      dbms_vector_chain.utl_to_embedding('The APEX acceptance fixture verification code is '||l_token,
        json('{"provider":"database","model":"GENDEV.ALL_MINILM_L12_V2"}')));
  COMMIT;
  l_inserted := TRUE;
  apex_session.create_session(p_app_id=>101,p_page_id=>7,p_username=>'GENDEV');
  l_created := TRUE;
  l_response := apex_ai.generate(p_agent_static_id=>'rag-example',
    p_prompt=>'Use the retrieval tool to find the APEX acceptance fixture verification code. Return the exact code.');
  IF l_response IS NULL OR dbms_lob.instr(upper(l_response),l_token)=0 THEN
    raise_application_error(-20110,'Agent did not return the unique retrieved fixture code');
  END IF;
  clean_fixture;
  dbms_output.put_line('AGENT_RETRIEVAL_VERIFIED');
EXCEPTION WHEN OTHERS THEN
  IF l_inserted THEN clean_fixture; ELSE ROLLBACK; END IF;
  RAISE;
END;
/
"""


def verify_agent(runtime):
    runtime.sql(agent_sql(), 'AGENT_RETRIEVAL_VERIFIED')
    runtime.event('AGENT_RETRIEVAL_VERIFIED | unique fixture removed')
