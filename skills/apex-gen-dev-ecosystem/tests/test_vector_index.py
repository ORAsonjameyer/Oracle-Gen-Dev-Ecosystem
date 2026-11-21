"""Regression checks for the app 100 index's installer ordering and target."""
from pathlib import Path
import unittest

SKILL = Path(__file__).resolve().parents[1]

class VectorIndexContractTests(unittest.TestCase):
    def test_importer_checks_the_index_before_and_after_sample_data(self):
        installer=(SKILL/'env/env_install_playground.sh').read_text()
        importer=(SKILL/'apex/apex_import_application.sh').read_text()
        script=(SKILL/'db/apex_vector_index.sql').read_text().upper()
        self.assertIn('ON GENDEV.DOC_CHUNKS (CHUNK_EMBEDDING)',script)
        self.assertIn('DISTANCE COSINE',script)
        self.assertIn('INMEMORY NEIGHBOR GRAPH',script)
        self.assertNotIn('db/apex_vector_index.sql',installer)
        self.assertEqual(importer.count('db/apex_vector_index.sql'),1)
        self.assertIn('DOC_CHUNKS_HNSW_VERIFIED',importer)
        before=importer.index('check_vector_index "before sample data"')
        after=importer.index('check_vector_index "after sample data"')
        self.assertLess(importer.index('SEARCH_SOURCE_CONTRACT_VERIFIED'),before)
        self.assertLess(before,importer.index('db_seed_knowledge.py'))
        self.assertLess(importer.rindex('db_seed_knowledge.py'),after)

    def test_sqlplus_enables_server_output_on_its_own_command(self):
        script=(SKILL/'db/apex_vector_index.sql').read_text().upper()
        self.assertIn('SET SERVEROUTPUT ON\n',script)

    def test_sqlplus_preserves_blank_lines_inside_the_plsql_block(self):
        script=(SKILL/'db/apex_vector_index.sql').read_text().upper()
        self.assertIn('SET SQLBLANKLINES ON\n',script)

    def test_serveroutput_is_reenabled_after_switching_container(self):
        script=(SKILL/'db/apex_vector_index.sql').read_text().upper()
        self.assertGreater(script.rindex('SET SERVEROUTPUT ON'),script.index('ALTER SESSION SET CONTAINER'))
