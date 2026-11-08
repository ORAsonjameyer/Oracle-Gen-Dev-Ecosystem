"""Regression checks for the canonical app's component contract."""
from pathlib import Path
import shutil
import sys
import tempfile
import unittest

SKILL = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(SKILL / 'apex'))
sys.path.insert(0, str(SKILL / 'env'))
from apex_verify_application import verify_source
from env_runtime import APP

class CanonicalSourceTests(unittest.TestCase):
    def test_current_source_passes_and_search_drift_fails(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / 'app'
            shutil.copytree(APP, root)
            verify_source(root)
            config = root / 'shared-components/search-configs/vector-search.apx'
            config.write_text(config.read_text().replace('tableName: KNOWLEDGE_SEARCH', 'tableName: WRONG_VIEW'))
            with self.assertRaises(ValueError):
                verify_source(root)

    def test_build_from_starter_uses_current_contract(self):
        from apex_generate_application import build_source
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            login = root / 'pages/p09999-login.apx'
            login.parent.mkdir(parents=True)
            login.write_text('page 9999 (\n    name: Login Page\n    pageItem P9999_USERNAME (\n        type: textField\n    )\n    pageItem P9999_PASSWORD (\n        type: password\n    )\n    pageItem P9999_REMEMBER (\n        type: checkbox\n    )\n)\n')
            theme = root / 'shared-components/themes/universal-theme/theme.apx'
            theme.parent.mkdir(parents=True)
            theme.write_text('theme universal-theme (\n    name: Universal Theme\n    themeNumber: 42\n    baseTheme: ut-26.2\n    style {\n        currentThemeStyle: @/vita\n    }\n)\n')
            build_source(root)
            verify_source(root)
            self.assertEqual((root/'supporting-objects/install-scripts/install.sql').read_text().rstrip(),
                             (SKILL/'db/apex_supporting_objects.sql').read_text().rstrip())
            self.assertTrue((root/'shared-components/static-files/icons/app-icon-512.png').is_file())

class AcceptanceContractTests(unittest.TestCase):
    def test_installed_search_gate_targets_current_app(self):
        sql = (SKILL / 'apex/apex_verify_search_source.sql').read_text()
        self.assertIn("c.table_name = 'KNOWLEDGE_SEARCH'", sql)
        self.assertIn("c.label = 'Vector-Search'", sql)
        self.assertIn('s.page_id = 6', sql)

    def test_metadata_gate_includes_current_pages_and_components(self):
        from apex_verify_application import metadata_sql
        sql = metadata_sql()
        for text in ('KNOWLEDGE_SEARCH','Vector-Search','P6_SEARCH','DOC_CHUNKS','DOCUMENTATION_CHUNKER'):
            self.assertIn(text, sql)

    def test_supporting_object_changes_are_rejected(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / 'app'
            shutil.copytree(APP, root)
            script = root / 'supporting-objects/install-scripts/install.sql'
            script.write_text(script.read_text().replace('varchar2(4000)', 'varchar2(3999)', 1))
            with self.assertRaises(ValueError):
                verify_source(root)

    def test_generation_resources_are_present_without_an_app_export(self):
        from apex_generate_application import generation_resources
        assets = generation_resources()
        self.assertTrue(assets['supporting_sql'].is_file())
        self.assertEqual(len(assets['icons']), 5)
        self.assertTrue(all(p.is_file() for p in assets['icons']))
        self.assertTrue(assets['artwork'].is_file())

    def test_import_checks_current_model_and_does_not_require_seeded_rows(self):
        script = (SKILL / 'apex/apex_import_application.sh').read_text()
        self.assertNotIn('KNOWLEDGE_ROWS=8', script)
        self.assertIn('ALL_MINILM_L12_V2', script)
        self.assertIn('DOC_CHUNKS', script)

    def test_agent_sql_uses_sql_language_annotation(self):
        from apex_generate_application import build_source
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp)
            login=root/'pages/p09999-login.apx';login.parent.mkdir(parents=True);login.write_text('page 9999 (\n    name: Login Page\n    pageItem P9999_USERNAME (\n        type: textField\n    )\n    pageItem P9999_PASSWORD (\n        type: password\n    )\n    pageItem P9999_REMEMBER (\n        type: checkbox\n    )\n)\n')
            theme=root/'shared-components/themes/universal-theme/theme.apx';theme.parent.mkdir(parents=True);theme.write_text('theme universal-theme (\n    baseTheme: ut-26.2\n    style {\n        currentThemeStyle: @/vita\n    }\n)\n')
            build_source(root)
            agent=(root/'shared-components/ai-agents/rag-example.apx').read_text()
            self.assertIn('```sql',agent)

    def test_navigation_drift_is_rejected(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp)/'app'; shutil.copytree(APP,root)
            menu=root/'shared-components/lists/navigation-menu.apx'
            menu.write_text(menu.read_text().replace('page: 6','page: 1',1))
            with self.assertRaises(ValueError):
                verify_source(root)

    def test_page_behavior_drift_is_rejected(self):
        changes=[
            ('pages/p00002-knowledge-sources.apx', 'ALL_MINILM_L12_V2', 'WRONG_MODEL'),
            ('pages/p00003-insert-knowledge-document.apx', 'dbms_crypto.hash_sh256', 'dbms_crypto.hash_sh1'),
            ('pages/p00006-vector-search.apx', 'searchAsYouType: false', 'searchAsYouType: true'),
            ('pages/p00007-rag-search.apx', 'containerSelector: .rag-chat-container', 'containerSelector: .wrong'),
        ]
        for file, old, new in changes:
            with self.subTest(file=file), tempfile.TemporaryDirectory() as tmp:
                root=Path(tmp)/'app'; shutil.copytree(APP,root)
                p=root/file; text=p.read_text(); self.assertIn(old,text); p.write_text(text.replace(old,new))
                with self.assertRaises(ValueError): verify_source(root)

    def test_search_configuration_must_use_table_source_and_agent_query(self):
        changes=[
          ('shared-components/search-configs/vector-search.apx','tableName: KNOWLEDGE_SEARCH','type: sqlQuery\n        tableName: KNOWLEDGE_SEARCH'),
          ('shared-components/ai-agents/rag-example.apx','fetch first 5 rows only','fetch first 50 rows only'),
          ('pages/p00006-vector-search.apx','slot: searchFieldAndSmartFilters','slot: regionBody'),
        ]
        for file,old,new in changes:
            with self.subTest(file=file), tempfile.TemporaryDirectory() as tmp:
                root=Path(tmp)/'app';shutil.copytree(APP,root);p=root/file
                text=p.read_text();self.assertIn(old,text);p.write_text(text.replace(old,new))
                with self.assertRaises(ValueError):verify_source(root)

    def test_metadata_gate_checks_actual_button_wiring(self):
        from apex_verify_application import metadata_sql
        sql=metadata_sql()
        for part in ('apex_appl_page_comp_da_acts','NATIVE_EXECUTE_PLSQL_CODE','NATIVE_OPEN_AI_ASSISTANT','.rag-chat-container'):
            self.assertIn(part,sql)

    def test_source_gate_rejects_missing_login_item(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)/'app'; shutil.copytree(APP,root)
            p=root/'pages/p09999-login.apx';p.write_text(p.read_text().replace('pageItem P9999_PASSWORD (','pageItem P9999_WRONG ('))
            with self.assertRaises((ValueError,KeyError)): verify_source(root)

    def test_search_region_does_not_override_the_native_layout(self):
        changes=[('useAsInitialResult','        useAsInitialResult: true\n'),('customLayout','            customLayout: true\n')]
        for label,addition in changes:
            with self.subTest(label=label), tempfile.TemporaryDirectory() as tmp:
                root=Path(tmp)/'app';shutil.copytree(APP,root)
                p=root/'pages/p00006-vector-search.apx';text=p.read_text()
                if label=='useAsInitialResult':text=text.replace('            searchConfig: @vector-search\n','            searchConfig: @vector-search\n'+addition)
                else:text=text.replace('            template: @/search-results-container\n','            template: @/search-results-container\n'+addition)
                p.write_text(text)
                with self.assertRaises(ValueError):verify_source(root)


class AdditionalSourceContractTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        login = self.root / 'pages/p09999-login.apx'
        login.parent.mkdir(parents=True)
        login.write_text('page 9999 (\n    name: Login Page\n    pageItem P9999_USERNAME (\n        type: textField\n    )\n    pageItem P9999_PASSWORD (\n        type: password\n    )\n    pageItem P9999_REMEMBER (\n        type: checkbox\n    )\n)\n')
        theme = self.root / 'shared-components/themes/universal-theme/theme.apx'
        theme.parent.mkdir(parents=True)
        theme.write_text('theme universal-theme (\n    themeNumber: 42\n    baseTheme: ut-26.2\n    style {\n        currentThemeStyle: @/vita\n    }\n)\n')
        from apex_generate_application import build_source
        build_source(self.root)
        verify_source(self.root)

    def test_rejects_changed_model_configuration(self):
        service = self.root / 'workspace-components/generative-ai-services/LOCAL-GRANITE.apx'
        service.write_text(service.read_text().replace('providerApi: responses', 'providerApi: chat'))
        with self.assertRaises(ValueError):
            verify_source(self.root)

    def test_rejects_changed_form_behavior(self):
        page = self.root / 'pages/p00003-insert-knowledge-document.apx'
        page.write_text(page.read_text().replace('databaseAction: delete', 'databaseAction: update'))
        with self.assertRaises(ValueError):
            verify_source(self.root)

    def test_rejects_changed_static_asset(self):
        image = self.root / 'shared-components/static-files/icons/app-icon-512.png'
        image.write_bytes(b'changed image')
        with self.assertRaisesRegex(ValueError, 'static image'):
            verify_source(self.root)

    def test_installed_checks_include_ords_rag_and_navigation(self):
        from apex_verify_application import metadata_sql
        sql = metadata_sql()
        self.assertIn("page_alias='ORDS-RAG'", sql)
        self.assertIn('apex_application_list_entries', sql)
        self.assertIn("entry_text='ORDS RAG'", sql)
