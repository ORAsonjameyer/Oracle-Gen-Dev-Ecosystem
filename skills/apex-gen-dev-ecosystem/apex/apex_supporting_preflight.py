"""Read-only comparison of app 100's schema to its tracked supporting objects."""
import re
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'env'))
from env_runtime import Runtime

TOKEN = re.compile(r"'(?:(?:'')|[^'])*'|\"(?:(?:\"\")|[^\"])*\"|--[^\n]*|/\*[\s\S]*?\*/|[A-Za-z][A-Za-z0-9_$#]*|[0-9]+|:=|=>|<=|>=|<>|!=|\|\||\*\*|[^\s]", re.MULTILINE)


def sql_tokens(source):
    result = []
    for token in TOKEN.findall(source):
        if token.startswith(('--', '/*')):
            continue
        result.append(token if token.startswith(("'", '"')) else token.lower())
    return result


def check_source(expected, observed):
    if sql_tokens(expected) != sql_tokens(observed):
        raise ValueError('Installed DOCUMENTATION_CHUNKER body differs from the tracked supporting-object script')


REQUIRED = {('TABLE','DOCUMENTATION_TAB'), ('TABLE','DOC_CHUNKS'),
            ('VIEW','KNOWLEDGE_SEARCH'), ('PACKAGE','DOCUMENTATION_CHUNKER'),
            ('PACKAGE BODY','DOCUMENTATION_CHUNKER')}


def classify_objects(rows):
    """Distinguish an empty target from a complete, valid object inventory."""
    if not rows:
        return 'ABSENT'
    observed={(kind,name) for kind,name,status in rows}
    if len(rows) != len(REQUIRED) or observed != REQUIRED or any(status != 'VALID' for _,_,status in rows):
        raise ValueError('Supporting objects are incomplete, invalid or have conflicting types; existing objects preserved')
    return 'PRESENT'


def inventory(runtime):
    output = runtime.sql("select 'OBJECT|'||object_type||'|'||object_name||'|'||status from user_objects where object_name in ('DOCUMENTATION_TAB','DOC_CHUNKS','KNOWLEDGE_SEARCH','DOCUMENTATION_CHUNKER') order by object_type, object_name;\nprompt SUPPORTING_INVENTORY_QUERY_COMPLETE", 'SUPPORTING_INVENTORY_QUERY_COMPLETE')
    rows=[]
    for line in output.splitlines():
        if line.startswith('OBJECT|'):
            parts=line.strip().split('|')
            if len(parts)!=4:
                raise ValueError('Malformed supporting-object inventory')
            rows.append(tuple(parts[1:]))
    state=classify_objects(rows)
    runtime.event('SUPPORTING_OBJECT_INVENTORY_'+state)
    return state


def expected_body():
    path = Path(__file__).resolve().parents[1] / 'db/apex_supporting_objects.sql'
    text = path.read_text()
    match = re.search(r'create\s+or\s+replace\s+(package\s+body\s+documentation_chunker\b[\s\S]*?end\s+documentation_chunker\s*;)', text, re.I)
    if not match:
        raise ValueError('Tracked supporting-object package body is missing')
    return match.group(1)


def expected_view():
    text = (Path(__file__).resolve().parents[1]/'db/apex_supporting_objects.sql').read_text()
    match = re.search(r'create\s+view\s+knowledge_search\s+as\s+([\s\S]*?);\s*$', text, re.I)
    if not match:
        raise ValueError('Tracked KNOWLEDGE_SEARCH view is missing')
    return match.group(1)


def check_view(observed):
    if sql_tokens(expected_view()) != sql_tokens(observed.rstrip().removesuffix(';')):
        raise ValueError('Installed KNOWLEDGE_SEARCH view differs from the tracked definition')


def schema_sql():
    return """
DECLARE
  n PLS_INTEGER;
  PROCEDURE require_count(actual PLS_INTEGER, wanted PLS_INTEGER, label VARCHAR2) IS
  BEGIN
    IF actual <> wanted THEN
      raise_application_error(-20080, 'Supporting schema mismatch: ' || label);
    END IF;
  END;
BEGIN
  SELECT COUNT(*) INTO n FROM user_tab_columns
   WHERE table_name IN ('DOCUMENTATION_TAB','DOC_CHUNKS');
  require_count(n,11,'column count');
  SELECT COUNT(*) INTO n FROM user_tab_columns WHERE
     (table_name='DOCUMENTATION_TAB' AND column_name='ID' AND data_type='NUMBER' AND identity_column='YES' AND default_on_null='YES' AND nullable='N') OR
     (table_name='DOCUMENTATION_TAB' AND column_name IN ('DOCUMENT_TITLE','FILENAME','MIME_TYPE') AND data_type='VARCHAR2' AND char_length=255 AND nullable='Y') OR
     (table_name='DOCUMENTATION_TAB' AND column_name='DOCUMENT_HASH' AND data_type='VARCHAR2' AND char_length=64 AND nullable='Y') OR
     (table_name='DOCUMENTATION_TAB' AND column_name='UPDATED_AT' AND data_type='DATE' AND nullable='Y') OR
     (table_name='DOCUMENTATION_TAB' AND column_name='DATA' AND data_type='BLOB' AND nullable='Y') OR
     (table_name='DOC_CHUNKS' AND column_name='DOC_ID' AND data_type='NUMBER' AND nullable='Y') OR
     (table_name='DOC_CHUNKS' AND column_name='CHUNK_ID' AND data_type='NUMBER' AND nullable='N') OR
     (table_name='DOC_CHUNKS' AND column_name='CHUNK_DATA' AND data_type='VARCHAR2' AND char_length=4000 AND nullable='Y') OR
     (table_name='DOC_CHUNKS' AND column_name='CHUNK_EMBEDDING' AND data_type='VECTOR' AND nullable='Y');
  require_count(n,11,'column definitions');
  SELECT COUNT(*) INTO n FROM user_tab_identity_cols WHERE table_name='DOCUMENTATION_TAB' AND column_name='ID' AND generation_type='BY DEFAULT';
  require_count(n,1,'identity generation');
  SELECT COUNT(*) INTO n FROM user_constraints c JOIN user_cons_columns cc ON cc.constraint_name=c.constraint_name
   WHERE c.status='ENABLED' AND c.validated='VALIDATED' AND cc.position=1 AND (
     (c.constraint_name='PK_DOCUMENTATION_TAB' AND c.constraint_type='P' AND c.table_name='DOCUMENTATION_TAB' AND cc.column_name='ID') OR
     (c.constraint_name='UK_DOC_HASH' AND c.constraint_type='U' AND c.table_name='DOCUMENTATION_TAB' AND cc.column_name='DOCUMENT_HASH') OR
     (c.constraint_name='PK_DOC_CHUNKS' AND c.constraint_type='P' AND c.table_name='DOC_CHUNKS' AND cc.column_name='CHUNK_ID') OR
     (c.constraint_name='FK_CHUNK_DOC' AND c.constraint_type='R' AND c.table_name='DOC_CHUNKS' AND cc.column_name='DOC_ID' AND c.r_constraint_name='PK_DOCUMENTATION_TAB' AND c.delete_rule='NO ACTION'));
  require_count(n,4,'primary, unique and foreign keys');
  SELECT COUNT(*) INTO n FROM user_cons_columns WHERE constraint_name IN ('PK_DOCUMENTATION_TAB','UK_DOC_HASH','PK_DOC_CHUNKS','FK_CHUNK_DOC');
  require_count(n,4,'single-column constraints');
  SELECT COUNT(*) INTO n FROM user_indexes i JOIN user_ind_columns c ON i.index_name=c.index_name
   WHERE i.index_name='I_FK_CHUNK_DOC' AND i.table_name='DOC_CHUNKS' AND i.status='VALID' AND c.column_name='DOC_ID' AND c.column_position=1;
  require_count(n,1,'foreign-key index');
  SELECT COUNT(*) INTO n FROM user_ind_columns WHERE index_name='I_FK_CHUNK_DOC';
  require_count(n,1,'foreign-key index columns');
  dbms_output.put_line('SUPPORTING_TABLE_STRUCTURE_VERIFIED');
END;
/
"""


def verify_view(runtime):
    output=runtime.sql("select 'VIEWHEX|'||rawtohex(utl_raw.cast_to_raw(text_vc)) from user_views where view_name='KNOWLEDGE_SEARCH';")
    lines=[line.split('|',1)[1].strip() for line in output.splitlines() if line.startswith('VIEWHEX|')]
    if len(lines)!=1:
        raise ValueError('Installed KNOWLEDGE_SEARCH view definition is unavailable')
    check_view(bytes.fromhex(lines[0]).decode('utf-8'))
    runtime.event('SUPPORTING_VIEW_VERIFIED')


def read_body(runtime):
    output = runtime.sql("select 'BODYHEX|' || rawtohex(utl_raw.cast_to_raw(text)) from user_source where name='DOCUMENTATION_CHUNKER' and type='PACKAGE BODY' order by line;")
    pieces = []
    for line in output.splitlines():
        if line.startswith('BODYHEX|'):
            pieces.append(bytes.fromhex(line.split('|', 1)[1].strip()).decode('utf-8'))
    if not pieces:
        raise ValueError('Installed DOCUMENTATION_CHUNKER body is missing')
    return ''.join(pieces)


def verify_body(runtime):
    check_source(expected_body(), read_body(runtime))
    runtime.event('SUPPORTING_PACKAGE_BODY_VERIFIED')


if __name__ == '__main__':
    try:
        runtime = Runtime()
        if inventory(runtime) == 'PRESENT':
            verify_body(runtime)
            verify_view(runtime)
            runtime.sql(schema_sql(), 'SUPPORTING_TABLE_STRUCTURE_VERIFIED')
            runtime.event('SUPPORTING_TABLE_STRUCTURE_VERIFIED')
    except (ValueError, RuntimeError) as exc:
        print(str(exc), file=sys.stderr)
        sys.exit(1)
