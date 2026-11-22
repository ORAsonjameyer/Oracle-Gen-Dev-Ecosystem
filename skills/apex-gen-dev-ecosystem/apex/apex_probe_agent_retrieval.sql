-- Verify independent retrieval and then the agent answer with the same isolated fixture.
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
