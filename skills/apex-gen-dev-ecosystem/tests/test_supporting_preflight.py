"""Fail-closed tests for comparisons of installed supporting-object source."""
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

SKILL = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(SKILL / 'apex'))
sys.path.insert(0, str(SKILL / 'env'))
from apex_supporting_preflight import sql_tokens, check_source

class SupportingPreflightTests(unittest.TestCase):
    def test_ignores_formatting_and_comments_but_not_string_content(self):
        self.assertEqual(sql_tokens("BEGIN -- c\n x := 'Ab c'; END;"), sql_tokens("begin x:='Ab c'; end;"))
        self.assertNotEqual(sql_tokens("BEGIN x:='Ab c'; END;"), sql_tokens("begin x:='ab c'; end;"))
    def test_changed_package_body_is_rejected(self):
        expected="package body doc as begin x := 'A'; end;"
        check_source(expected, expected)
        with self.assertRaises(ValueError):
            check_source(expected, expected.replace("'A'", "'B'"))

    def test_verification_reads_installed_source_and_requires_match(self):
        from apex_supporting_preflight import verify_body, expected_body
        class FakeRuntime:
            def __init__(self, body): self.body, self.events = body, []
            def sql(self, query): return '\n'.join('BODYHEX|'+line.encode().hex() for line in self.body.splitlines(keepends=True))
            def event(self, event): self.events.append(event)
        runtime=FakeRuntime(expected_body())
        verify_body(runtime)
        self.assertEqual(runtime.events,['SUPPORTING_PACKAGE_BODY_VERIFIED'])
        with self.assertRaises(ValueError):
            verify_body(FakeRuntime(expected_body().replace('savepoint doc_chunks_rebuild;', 'null;')))

    def test_object_inventory_rejects_partial_schema(self):
        from apex_supporting_preflight import classify_objects
        required={('TABLE','DOCUMENTATION_TAB'),('TABLE','DOC_CHUNKS'),('VIEW','KNOWLEDGE_SEARCH'),('PACKAGE','DOCUMENTATION_CHUNKER'),('PACKAGE BODY','DOCUMENTATION_CHUNKER')}
        self.assertEqual(classify_objects([]),'ABSENT')
        self.assertEqual(classify_objects([(kind,name,'VALID') for kind,name in required]),'PRESENT')
        with self.assertRaises(ValueError): classify_objects([('TABLE','DOC_CHUNKS','VALID')])
        with self.assertRaises(ValueError): classify_objects([(kind,name,'INVALID') for kind,name in required])

    def test_importer_checks_package_source_before_import(self):
        script=(SKILL/'apex/apex_import_application.sh').read_text()
        self.assertIn('apex_supporting_preflight.py',script)
        self.assertLess(script.index('apex_supporting_preflight.py'), script.index('apex import -input'))

    def test_view_definition_detects_a_changed_join(self):
        from apex_supporting_preflight import expected_view, check_view
        expected = expected_view()
        check_view(expected)
        with self.assertRaises(ValueError):
            check_view(expected.replace('left join','inner join'))

    def test_table_contract_checks_identity_constraints_and_fk(self):
        from apex_supporting_preflight import schema_sql
        sql = schema_sql().upper()
        for required in ('IDENTITY_COLUMN', 'PK_DOCUMENTATION_TAB', 'FK_CHUNK_DOC', 'I_FK_CHUNK_DOC'):
            self.assertIn(required, sql)

    def test_importer_checks_identity_before_creating_fresh_schema(self):
        script=(SKILL/'apex/apex_import_application.sh').read_text()
        self.assertIn('SUPPORTING_OBJECT_INVENTORY_ABSENT',script)
        self.assertIn('@$SOURCE_DIR/supporting-objects/install-scripts/install.sql',script)
        self.assertLess(script.index('EXISTING_APP='),script.index('@$SOURCE_DIR/supporting-objects/install-scripts/install.sql'))
        self.assertLess(script.index('apex validate -input'),script.index('@$SOURCE_DIR/supporting-objects/install-scripts/install.sql'))

    def test_inventory_requires_success_marker_before_declaring_absent(self):
        from apex_supporting_preflight import inventory
        class FakeRuntime:
            def __init__(self): self.events=[]
            def sql(self,query,marker=None):
                if marker != 'SUPPORTING_INVENTORY_QUERY_COMPLETE':
                    raise AssertionError('inventory did not require its SQL success marker')
                return 'SUPPORTING_INVENTORY_QUERY_COMPLETE\n'
            def event(self,value): self.events.append(value)
        runtime=FakeRuntime()
        self.assertEqual(inventory(runtime),'ABSENT')
