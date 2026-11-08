"""Functional probes and isolated fixtures for the canonical application."""

from contextlib import contextmanager
import re
import secrets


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
  l_doc_id NUMBER; l_chunk_id NUMBER; l_token VARCHAR2(64); l_retrieval_count PLS_INTEGER;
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
  apex_session.create_session(p_app_id=>100,p_page_id=>7,p_username=>'GENDEV');
  l_created := TRUE;
  -- Verify the configured retrieval independently of the LLM response. The
  -- same top-five boundary is used by the agent's retrieval tool.
  SELECT COUNT(*) INTO l_retrieval_count
    FROM (
      SELECT primary_key_1, description
        FROM TABLE(apex_search.search(
          p_search_static_ids => apex_t_varchar2('vector-search'),
          p_search_expression => 'APEX acceptance fixture verification code'))
       ORDER BY distance
       FETCH FIRST 5 ROWS ONLY
    )
   WHERE primary_key_1=TO_CHAR(l_chunk_id)
     AND INSTR(UPPER(description), l_token)>0;
  IF l_retrieval_count<>1 THEN
    raise_application_error(-20112,'Independent search did not return the expected fixture in the top five');
  END IF;
  dbms_output.put_line('INDEPENDENT_RETRIEVAL_VERIFIED');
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
    output = runtime.sql(agent_sql(), 'AGENT_RETRIEVAL_VERIFIED')
    if not re.search(r'^INDEPENDENT_RETRIEVAL_VERIFIED\s*$', output, re.M):
        raise RuntimeError('Independent retrieval did not report success')
    runtime.event('INDEPENDENT_RETRIEVAL_VERIFIED | top-five fixture matched')
    runtime.event('AGENT_RETRIEVAL_VERIFIED | unique fixture removed')


def fixture_sql(token, cleanup=False):
    """Create or remove only the uniquely tagged search fixture."""
    if not re.fullmatch(r'[0-9a-f]{24}', token):
        raise ValueError('Invalid search fixture identifier')
    identifier = -int(token, 16) - 1
    title = 'APEX search fixture ' + token
    if cleanup:
        return f"""
DECLARE n PLS_INTEGER;
BEGIN
  DELETE FROM doc_chunks WHERE chunk_id={identifier} AND doc_id={identifier}
    AND EXISTS (SELECT 1 FROM documentation_tab WHERE id={identifier} AND document_title='{title}');
  DELETE FROM documentation_tab WHERE id={identifier} AND document_title='{title}'
    AND NOT EXISTS (SELECT 1 FROM doc_chunks WHERE doc_id={identifier});
  SELECT COUNT(*) INTO n FROM documentation_tab WHERE id={identifier} AND document_title='{title}';
  IF n<>0 THEN raise_application_error(-20121,'Search fixture cleanup incomplete'); END IF;
  COMMIT;
  dbms_output.put_line('SEARCH_FIXTURE_REMOVED');
END;
/
"""
    return f"""
DECLARE
  n PLS_INTEGER;
  fixture_text VARCHAR2(255) := '{title}';
BEGIN
  SELECT (SELECT COUNT(*) FROM documentation_tab WHERE id={identifier} OR document_title='{title}') +
         (SELECT COUNT(*) FROM doc_chunks WHERE chunk_id={identifier}) INTO n FROM dual;
  IF n<>0 THEN raise_application_error(-20120,'Search fixture identifier collision'); END IF;
  INSERT INTO documentation_tab(id,document_title,filename,mime_type)
    VALUES ({identifier}, fixture_text, 'acceptance-fixture.txt','text/plain');
  INSERT INTO doc_chunks(doc_id,chunk_id,chunk_data,chunk_embedding)
    VALUES ({identifier},{identifier},fixture_text,
      dbms_vector_chain.utl_to_embedding(fixture_text,
        json('{{"provider":"database","model":"GENDEV.ALL_MINILM_L12_V2"}}')));
  COMMIT;
  dbms_output.put_line('SEARCH_FIXTURE_CREATED');
EXCEPTION WHEN OTHERS THEN
  ROLLBACK;
  RAISE;
END;
/
"""


@contextmanager
def search_fixture(runtime):
    """Commit one isolated fixture for HTTP sessions and remove it on exit."""
    token = secrets.token_hex(12)
    runtime.sql(fixture_sql(token), 'SEARCH_FIXTURE_CREATED')
    try:
        yield 'APEX search fixture ' + token
    finally:
        runtime.sql(fixture_sql(token, cleanup=True), 'SEARCH_FIXTURE_REMOVED')
