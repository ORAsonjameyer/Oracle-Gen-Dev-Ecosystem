"""Functional probes and isolated fixtures for the canonical application."""

from contextlib import contextmanager
from pathlib import Path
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
    script = Path(__file__).with_name('apex_probe_pdf_pipeline.sql').read_text(encoding='utf-8')
    return script.replace('__PDF_HEX__', make_pdf().hex().upper())


def verify_pipeline(runtime):
    runtime.sql(pipeline_sql(), 'PIPELINE_ROLLBACK_VERIFIED')
    runtime.event('PDF_HASH_AND_CHUNK_ROLLBACK_VERIFIED')


def agent_sql():
    """Load the retrieval and agent check with its own fixture cleanup."""
    return Path(__file__).with_name('apex_probe_agent_retrieval.sql').read_text(encoding='utf-8')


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
