"""The document pipeline probe must use a rollback-safe, valid PDF fixture."""
from pathlib import Path
import sys
import unittest
SKILL=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(SKILL/'apex'))

class FunctionalProbeTests(unittest.TestCase):
    def test_pdf_has_consistent_xref_and_expected_text(self):
        from apex_functional_probe import make_pdf
        pdf=make_pdf()
        self.assertTrue(pdf.startswith(b'%PDF-1.4'))
        self.assertIn(b'APEX playground acceptance fixture',pdf)
        pos=int(pdf.split(b'startxref\n')[1].splitlines()[0])
        self.assertTrue(pdf[pos:].startswith(b'xref\n'))
    def test_pipeline_probe_rolls_back_on_success_and_failure(self):
        from apex_functional_probe import pipeline_sql
        sql=pipeline_sql().upper()
        self.assertIn('SAVEPOINT ACCEPTANCE_PROBE',sql)
        self.assertIn('DOCUMENTATION_CHUNKER.REBUILD_ALL',sql)
        self.assertGreaterEqual(sql.count('ROLLBACK TO ACCEPTANCE_PROBE'),2)
        self.assertNotIn('COMMIT',sql)
        self.assertIn('PIPELINE_ROLLBACK_VERIFIED',sql)

    def test_probe_requires_a_database_success_marker(self):
        from apex_functional_probe import verify_pipeline
        class Fake:
            def __init__(self): self.events=[]
            def sql(self,sql,marker):
                if marker != 'PIPELINE_ROLLBACK_VERIFIED': raise AssertionError('missing marker')
                return marker
            def event(self,value): self.events.append(value)
        runtime=Fake(); verify_pipeline(runtime)
        self.assertEqual(runtime.events,['PDF_HASH_AND_CHUNK_ROLLBACK_VERIFIED'])

    def test_application_verifier_invokes_pipeline_probe(self):
        src=(SKILL/'apex/apex_verify_application.py').read_text()
        self.assertIn('verify_pipeline(runtime)',src)

    def test_agent_probe_uses_unique_fixture_and_always_cleans_up(self):
        from apex_functional_probe import agent_sql
        sql=agent_sql().upper()
        self.assertIn('APEX_AI.GENERATE',sql)
        self.assertIn("P_AGENT_STATIC_ID=>'RAG-EXAMPLE'",sql)
        self.assertIn('DELETE FROM DOC_CHUNKS',sql)
        self.assertIn('DELETE FROM DOCUMENTATION_TAB',sql)
        self.assertIn('EXCEPTION WHEN OTHERS',sql)
        self.assertIn('AGENT_RETRIEVAL_VERIFIED',sql)

    def test_application_verifier_invokes_agent_retrieval_probe(self):
        src=(SKILL/'apex/apex_verify_application.py').read_text()
        self.assertIn('verify_agent(runtime)',src)
