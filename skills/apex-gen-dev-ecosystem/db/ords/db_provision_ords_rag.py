#!/usr/bin/env python3
"""Provision the demo's protected ORDS credentials without exposing secrets."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'env'))
from env_runtime import Runtime

SQL = r"""
DECLARE
  l_client_count NUMBER;
  l_credential_count NUMBER;
  l_client ords_types.t_client_credentials;
  l_secret VARCHAR2(128);
BEGIN
  SELECT COUNT(*) INTO l_client_count FROM user_ords_clients WHERE name = 'GENDEV_RAG';
  SELECT COUNT(*) INTO l_credential_count FROM apex_workspace_credentials
    WHERE workspace = 'GENDEV' AND static_id = 'ORDS_RAG';
  IF l_client_count = 0 AND l_credential_count = 0 THEN
    l_secret := RAWTOHEX(sys.dbms_crypto.randombytes(32));
    l_client := ords_security.register_client(
      p_name => 'GENDEV_RAG', p_grant_type => 'client_credentials',
      p_support_email => 'gendev@example.org',
      p_client_secret => ords_types.oauth_client_secret(p_secret => l_secret));
    ords_security.grant_client_role(p_client_name => 'GENDEV_RAG',
      p_role_name => 'GENDEV_RAG_READER');
    apex_util.set_workspace(p_workspace => 'GENDEV');
    apex_credential.create_credential(
      p_credential_name => 'ORDS RAG', p_credential_static_id => 'ORDS_RAG',
      p_authentication_type => apex_credential.c_type_oauth_client_cred,
      p_allowed_urls => apex_t_varchar2('http://ords:8080/ords/gendev/'),
      p_prompt_on_install => FALSE);
    apex_credential.set_persistent_credentials(
      p_credential_static_id => 'ORDS_RAG',
      p_client_id => l_client.client_key.client_id, p_client_secret => l_secret);
    COMMIT;
  ELSIF l_client_count != 1 OR l_credential_count != 1 THEN
    raise_application_error(-20001, 'Partial ORDS RAG credentials exist; refusing to overwrite');
  END IF;
  dbms_output.put_line('ORDS_RAG_CREDENTIALS_PRESENT');
END;
/
"""

VERIFY_SQL = r"""
DECLARE
  l_response CLOB;
  l_count NUMBER;
BEGIN
  apex_session.create_session(p_app_id => 100, p_page_id => 8, p_username => 'GENDEV');
  l_response := apex_web_service.make_rest_request(
    p_url => 'http://ords:8080/ords/gendev/v1/knowledge/search/?query=vector',
    p_http_method => 'GET', p_credential_static_id => 'ORDS_RAG',
    p_token_url => 'http://ords:8080/ords/gendev/oauth/token');
  IF apex_web_service.g_status_code != 200 THEN
    raise_application_error(-20002, 'ORDS RAG HTTP status: ' || apex_web_service.g_status_code);
  END IF;
  SELECT COUNT(*) INTO l_count FROM JSON_TABLE(l_response, '$.items[*]'
    COLUMNS (document_title VARCHAR2(4000) PATH '$.document_title',
             chunk_text VARCHAR2(4000) PATH '$.chunk_text'))
    WHERE document_title IS NOT NULL AND chunk_text IS NOT NULL;
  IF l_count = 0 THEN
    raise_application_error(-20003, 'ORDS RAG returned no usable knowledge chunks');
  END IF;
  apex_session.delete_session;
  dbms_output.put_line('ORDS_RAG_RETRIEVAL_VERIFIED');
END;
/
"""

if __name__ == '__main__':
    runtime = Runtime()
    state = runtime.sql("""SELECT 'RAG_STATE=' ||
      (SELECT COUNT(*) FROM user_ords_modules WHERE name='gendev.rag') || ':' ||
      (SELECT COUNT(*) FROM user_ords_roles WHERE name='GENDEV_RAG_READER')
      FROM dual;""")
    if 'RAG_STATE=0:0' in state:
        source = Path(__file__).resolve().with_name('010_db_ords_rag_api.sql').read_text()
        source = source.replace('ALTER SESSION SET CONTAINER = FREEPDB1;', '')
        source = source.replace('ALTER SESSION SET CURRENT_SCHEMA = GENDEV;', '')
        runtime.sql(source)
    elif 'RAG_STATE=1:1' not in state:
        raise RuntimeError('Partial ORDS RAG module exists; refusing to overwrite')
    print(runtime.sql(SQL, 'ORDS_RAG_CREDENTIALS_PRESENT').strip())
    print(runtime.sql(VERIFY_SQL, 'ORDS_RAG_RETRIEVAL_VERIFIED').strip())
