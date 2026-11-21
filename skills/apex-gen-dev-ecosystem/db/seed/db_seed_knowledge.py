"""Install the previous knowledge examples without overwriting existing data."""
from pathlib import Path
import argparse
import hashlib
import re
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'env'))
from env_runtime import Runtime

REFERENCE = Path(__file__).resolve().parents[1] / 'reference/030_db_sample_data.sql'
DOCUMENTS = (
    ('APEX-PLAYGROUND', 'APEX Gen Dev Playground'),
    ('GROUNDED-APP-DEVELOPMENT', 'Grounded Application Development'),
    ('ORDS-VECTOR-GATEWAY', 'ORDS Vector Gateway'),
    ('ENTERPRISE-KNOWLEDGE-GOVERNANCE', 'Enterprise Knowledge Governance'),
)


def sample_chunks():
    values = re.findall(r"q'~(.*?)~'", REFERENCE.read_text(), re.S)
    if len(values) != 16 or any(values[i] != values[i + 1] for i in range(0, 16, 2)):
        raise ValueError('Previous sample seed does not contain the expected eight chunks')
    return values[::2]


def pdf_document(paragraphs):
    """Generate a small valid PDF containing the previous example text."""
    lines = []
    for paragraph in paragraphs:
        # Keep lines within a normal PDF page; input is the repository's ASCII seed.
        words = paragraph.split()
        line = ''
        for word in words:
            if len(line) + len(word) + 1 > 80:
                lines.append(line)
                line = word
            else:
                line = (line + ' ' + word).strip()
        if line:
            lines.append(line)
        lines.append('')
    commands = ['BT /F1 10 Tf 48 760 Td 14 TL']
    for line in lines:
        escaped = line.replace('\\', '\\\\').replace('(', '\\(').replace(')', '\\)')
        commands.append('(' + escaped + ') Tj T*')
    commands.append('ET')
    stream = ('\n'.join(commands) + '\n').encode('ascii')
    objects = [b'<< /Type /Catalog /Pages 2 0 R >>',
               b'<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
               b'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>',
               b'<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
               b'<< /Length '+str(len(stream)).encode()+b' >>\nstream\n'+stream+b'endstream']
    result = bytearray(b'%PDF-1.4\n')
    offsets = [0]
    for number, obj in enumerate(objects, 1):
        offsets.append(len(result))
        result.extend(str(number).encode()+b' 0 obj\n'+obj+b'\nendobj\n')
    xref = len(result)
    result.extend(b'xref\n0 '+str(len(offsets)).encode()+b'\n0000000000 65535 f \n')
    for offset in offsets[1:]:
        result.extend(f'{offset:010d} 00000 n \n'.encode())
    result.extend(b'trailer\n<< /Size '+str(len(offsets)).encode()+b' /Root 1 0 R >>\nstartxref\n'+str(xref).encode()+b'\n%%EOF\n')
    return bytes(result)


def seed_sql():
    chunks = sample_chunks()
    sections = []
    for i, (key, title) in enumerate(DOCUMENTS):
        texts = chunks[2*i:2*i+2]
        pdf = pdf_document(texts)
        digest = hashlib.sha256(pdf).hexdigest()
        # Inputs are repository-owned constants, not user-supplied SQL.
        if any("~" in value or "'" in value for value in (key, title, *texts)):
            raise ValueError('Unexpected characters in reference sample data')
        sections.append(f"""
  l_filename := 'gendev-examples/{key}.pdf';
  SELECT COUNT(*) INTO n FROM documentation_tab WHERE filename=l_filename;
  IF n>1 THEN raise_application_error(-20130,'Duplicate example filename; existing rows preserved'); END IF;
  IF n=0 THEN
    INSERT INTO documentation_tab(document_title,document_hash,filename,mime_type,updated_at,data)
      VALUES ('{title}','{digest}',l_filename,'application/pdf',SYSDATE,empty_blob())
      RETURNING id,data INTO l_doc_id,l_data;
    l_pdf := hextoraw('{pdf.hex().upper()}');
    dbms_lob.writeappend(l_data,utl_raw.length(l_pdf),l_pdf);
  ELSE
    SELECT id,data INTO l_doc_id,l_data FROM documentation_tab WHERE filename=l_filename;
    SELECT COUNT(*) INTO n FROM documentation_tab WHERE id=l_doc_id
      AND document_title='{title}' AND document_hash='{digest}'
      AND lower(rawtohex(dbms_crypto.hash(data,dbms_crypto.hash_sh256)))='{digest}';
    IF n<>1 THEN raise_application_error(-20131,'Example document differs; existing row preserved'); END IF;
  END IF;
""" + ''.join(f"""
  l_text := q'~{text}~';
  SELECT COUNT(*) INTO n FROM doc_chunks WHERE doc_id=l_doc_id AND chunk_data=l_text;
  IF n>1 THEN raise_application_error(-20132,'Duplicate example chunk; existing rows preserved'); END IF;
  IF n=0 THEN
    SELECT greatest(nvl(max(chunk_id),0),0)+1 INTO l_chunk_id FROM doc_chunks;
    INSERT INTO doc_chunks(doc_id,chunk_id,chunk_data,chunk_embedding)
      VALUES(l_doc_id,l_chunk_id,l_text,
        dbms_vector_chain.utl_to_embedding(l_text,
          json('{{"provider":"database","model":"GENDEV.ALL_MINILM_L12_V2"}}')));
  ELSE
    SELECT COUNT(*) INTO n FROM doc_chunks WHERE doc_id=l_doc_id AND chunk_data=l_text AND chunk_embedding IS NOT NULL;
    IF n<>1 THEN raise_application_error(-20133,'Example chunk has no embedding; existing row preserved'); END IF;
  END IF;
""" for text in texts))
    return """DECLARE
  l_filename VARCHAR2(255); l_text VARCHAR2(4000); l_doc_id NUMBER;
  l_chunk_id NUMBER; l_data BLOB; l_pdf RAW(32767); n PLS_INTEGER;
BEGIN
  LOCK TABLE documentation_tab IN EXCLUSIVE MODE;
  LOCK TABLE doc_chunks IN EXCLUSIVE MODE;
""" + '\n'.join(sections) + """
  COMMIT;
  dbms_output.put_line('KNOWLEDGE_SAMPLES_READY');
EXCEPTION WHEN OTHERS THEN
  ROLLBACK;
  RAISE;
END;
/
"""


def seed(runtime):
    runtime.sql(seed_sql(), 'KNOWLEDGE_SAMPLES_READY')
    runtime.event('knowledge-samples-ready | four reference documents and eight chunks')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--log')
    args = parser.parse_args()
    try:
        seed(Runtime(args.log))
    except Exception as exc:
        print(str(exc), file=sys.stderr)
        sys.exit(1)
