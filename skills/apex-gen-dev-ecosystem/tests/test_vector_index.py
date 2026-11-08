"""Regression checks for the app 100 index's installer ordering and target."""
from pathlib import Path
import unittest

SKILL = Path(__file__).resolve().parents[1]

class VectorIndexContractTests(unittest.TestCase):
    def test_index_follows_app_import_and_targets_the_real_vector_column(self):
        installer=(SKILL/'env/env_install_playground.sh').read_text()
        script=(SKILL/'db/apex_vector_index.sql').read_text().upper()
        self.assertIn('ON GENDEV.DOC_CHUNKS (CHUNK_EMBEDDING)',script)
        self.assertIn('DISTANCE COSINE',script)
        self.assertIn('INMEMORY NEIGHBOR GRAPH',script)
        self.assertLess(installer.index('apex_import_application.sh'),installer.index('db/apex_vector_index.sql'))
        self.assertIn('DOC_CHUNKS_HNSW_VERIFIED',installer)

    def test_sqlplus_enables_server_output_on_its_own_command(self):
        script=(SKILL/'db/apex_vector_index.sql').read_text().upper()
        self.assertIn('SET SERVEROUTPUT ON\n',script)

    def test_sqlplus_preserves_blank_lines_inside_the_plsql_block(self):
        script=(SKILL/'db/apex_vector_index.sql').read_text().upper()
        self.assertIn('SET SQLBLANKLINES ON\n',script)

    def test_serveroutput_is_reenabled_after_switching_container(self):
        script=(SKILL/'db/apex_vector_index.sql').read_text().upper()
        self.assertGreater(script.rindex('SET SERVEROUTPUT ON'),script.index('ALTER SESSION SET CONTAINER'))
