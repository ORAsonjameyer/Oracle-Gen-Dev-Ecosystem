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

class SearchFixtureTests(unittest.TestCase):
    def test_cleanup_runs_when_search_fails(self):
        from apex_functional_probe import search_fixture
        calls = []
        class Runtime:
            def sql(self, sql, marker):
                calls.append((sql, marker))
        with self.assertRaisesRegex(RuntimeError, 'search failed'):
            with search_fixture(Runtime()) as title:
                self.assertTrue(title.startswith('APEX search fixture '))
                raise RuntimeError('search failed')
        self.assertEqual([marker for _, marker in calls],
                         ['SEARCH_FIXTURE_CREATED', 'SEARCH_FIXTURE_REMOVED'])
        self.assertIn(title, calls[0][0])
        self.assertIn(title, calls[1][0])
        self.assertIn('AND document_title=', calls[1][0])

    def test_collision_does_not_trigger_fixture_cleanup(self):
        from apex_functional_probe import search_fixture
        calls = []
        class Runtime:
            def sql(self, sql, marker):
                calls.append(marker)
                raise RuntimeError('fixture creation failed')
        with self.assertRaises(RuntimeError):
            with search_fixture(Runtime()):
                self.fail('Fixture creation should have failed')
        self.assertEqual(calls, ['SEARCH_FIXTURE_CREATED'])

    def test_search_requires_its_own_fixture_in_results(self):
        from apex_verify_application import verify_search_response
        row = '<div class="a-ResultsItem-title">Existing document</div><div class="a-ResultsItem-description">text</div>'
        with self.assertRaisesRegex(ValueError, 'own fixture'):
            verify_search_response({'configs':[{'results':[{'row':row}]}]}, 'unique fixture')

class IndependentAgentRetrievalTests(unittest.TestCase):
    def test_retrieval_verifies_the_fixture_before_generation(self):
        from apex_functional_probe import agent_sql
        sql = agent_sql().upper()
        retrieval = sql.index('APEX_SEARCH.SEARCH')
        generation = sql.index('APEX_AI.GENERATE')
        self.assertLess(retrieval, generation)
        self.assertIn("APEX_T_VARCHAR2('VECTOR-SEARCH')", sql)
        self.assertIn('FETCH FIRST 5 ROWS ONLY', sql)
        self.assertIn('PRIMARY_KEY_1=TO_CHAR(L_CHUNK_ID)', sql)
        self.assertIn('INSTR(UPPER(DESCRIPTION), L_TOKEN)>0', sql)
        self.assertIn('INDEPENDENT_RETRIEVAL_VERIFIED', sql)

    def test_agent_success_without_retrieval_marker_fails(self):
        from apex_functional_probe import verify_agent
        class Runtime:
            def sql(self, sql, marker):
                return 'AGENT_RETRIEVAL_VERIFIED\n'
            def event(self, event):
                raise AssertionError('No success event expected')
        with self.assertRaisesRegex(RuntimeError, 'Independent retrieval'):
            verify_agent(Runtime())

    def test_both_success_markers_are_required(self):
        from apex_functional_probe import verify_agent
        class Runtime:
            events = []
            def sql(self, sql, marker):
                self.required_marker = marker
                return 'INDEPENDENT_RETRIEVAL_VERIFIED\nAGENT_RETRIEVAL_VERIFIED\n'
            def event(self, event):
                self.events.append(event)
        runtime = Runtime()
        verify_agent(runtime)
        self.assertEqual(runtime.required_marker, 'AGENT_RETRIEVAL_VERIFIED')
        self.assertEqual(len(runtime.events), 2)
