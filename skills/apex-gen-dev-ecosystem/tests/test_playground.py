"""Installation and reset regressions using fixtures, without a container runtime."""
from itertools import product
from pathlib import Path
import subprocess
import tempfile
import unittest
import sys
import json
import os
import shutil
import zipfile
from types import SimpleNamespace
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[3]
SKILL = ROOT / 'skills/apex-gen-dev-ecosystem'
sys.path.insert(0, str(SKILL / 'env'))
sys.path.insert(0, str(SKILL / 'apex'))


class ApplicationTests(unittest.TestCase):
    def test_missing_source_can_be_authored_from_starter_and_spec(self):
        from apex_generate_application import build_source
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            for name, text in {
                'pages/p09999-login.apx': 'native login must be preserved',
                'shared-components/themes/universal-theme/theme.apx':
                    'theme universal-theme (\n    themeNumber: 42\n    baseTheme: ut-26.1\n    style {\n        currentThemeStyle: @/vita\n    }\n)\n',
            }.items():
                p = root / name
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_text(text)
            build_source(root, SKILL / 'apex/apex_application_spec.md')
            page = (root / 'pages/p00002-semantic-search.apx').read_text()
            config = (root / 'shared-components/search-configs/knowledge-search.apx').read_text()
            self.assertIn('type: breadcrumb', page)
            self.assertIn('noResultsFoundMessage: No results for your search term.', page)
            self.assertNotIn('useAsInitialResult: true', page)
            self.assertNotIn('htmlDomId:', page)
            self.assertIn('tableName: GD_KNOWLEDGE_SEARCH_V', config)
            self.assertNotIn('sqlQuery', config)
            self.assertEqual((root / 'pages/p09999-login.apx').read_text(),
                             'native login must be preserved')
            self.assertIn('currentThemeStyle: @/iris',
                          (root / 'shared-components/themes/universal-theme/theme.apx').read_text())
            from apex_verify_application import verify_source
            verify_source(root)
            for filename,old,new in [
                ('shared-components/themes/universal-theme/theme.apx','@/iris','@/vita'),
                ('shared-components/search-configs/knowledge-search.apx','maxVectorDistance: 1','maxVectorDistance: 10'),
                ('workspace-components/vector-providers/LOCAL-ONNX-EMBEDDINGS.apx','GENDEV.ALL_MINILM_L12_V2','GENDEV.WRONG_MODEL'),
                ('pages/p00002-semantic-search.apx','slot: searchFieldAndSmartFilters','slot: regionBody'),
                ('pages/p00002-semantic-search.apx','searchConfig: @knowledge-search','useAsInitialResult: true\n            searchConfig: @knowledge-search'),
                ('application.apx','compatibilityMode: 24.2','compatibilityMode: 26.1'),
            ]:
                path=root/filename;original=path.read_text()
                with self.subTest(drift=filename+':'+new), self.assertRaises(ValueError):
                    path.write_text(original.replace(old,new))
                    verify_source(root)
                path.write_text(original)

    def test_missing_service_is_deferred_to_joint_import(self):
        from apex_prepare_local_ai_service import provision
        events=[]
        runtime=SimpleNamespace(sql=lambda _: 'GRANITE_SERVICE_PENDING_IMPORT',event=events.append)
        with patch('apex_prepare_local_ai_service.wait_model'):
            provision(runtime)
        self.assertTrue(any('pending' in event for event in events))

    def test_generation_preserves_nonempty_unknown_directory(self):
        from apex_generate_application import generate
        with tempfile.TemporaryDirectory() as temp:
            app=Path(temp);(app/'notes.txt').write_text('keep')
            with patch('apex_generate_application.APP',app), self.assertRaises(ValueError):
                generate(SimpleNamespace())
            self.assertEqual((app/'notes.txt').read_text(),'keep')

    def test_native_search_rejects_empty_or_unrendered_results(self):
        from apex_verify_application import verify_search_response
        for response in ({'configs': []}, {'error': 'checksum failed'},
                         {'configs': [{'results': [{'row': ''}] * 8}]}):
            with self.subTest(response=response), self.assertRaises(ValueError):
                verify_search_response(response)
        row = '<div class="a-ResultsItem-title">Title</div><div class="a-ResultsItem-description">Text</div>Distance: 0.4'
        verify_search_response({'configs': [{'results': [{'row': row}] * 8}]})

    def test_http_protocol_decodes_identifier_and_keeps_credentials_out_of_events(self):
        from apex_verify_application import native_search
        from urllib.parse import parse_qs
        login = '<input name="p_flow_id" value="100"><input name="p_flow_step_id" value="9999"><input name="p_instance" value="41"><input id="P9999_USERNAME"><input id="pContext" value="login-context">'
        home = '<input name="p_instance" value="42">'
        page = '<input id="P2_SEARCH"><input name="p_instance" value="42"><input id="pContext" value="search-context"><script>var options={"externalPageItem":"P2_SEARCH","ajaxIdentifier":"abc\\u002Fdef"};</script>'
        row = '<div class="a-ResultsItem-title">Title</div><div class="a-ResultsItem-description">Text</div>Distance: 0.4'
        replies = [login, json.dumps({'redirectURL':'r/gendev/app/home'}), home,
                   page, json.dumps({'configs':[{'results':[{'row':row}]*8}]})]
        calls = []
        class Opener:
            def open(self, request, timeout):
                calls.append(request)
                return SimpleNamespace(read=lambda:replies.pop(0).encode())
        events, sql = [], []
        runtime = SimpleNamespace(event=events.append,sql=sql.append)
        with patch('apex_verify_application.read_env',return_value={
                'HOST_PORT':'28181','APP_USER':'GENDEV','APP_USER_PASSWORD':'SECRET_TEST_VALUE'}):
            native_search(runtime,Opener())
        login_data = parse_qs(calls[1].data.decode())
        values = json.loads(login_data['p_json'][0])['pageItems']['itemsToSubmit']
        self.assertEqual(values[-1]['v'],'N')
        ajax_data = parse_qs(calls[4].data.decode())
        self.assertEqual(ajax_data['p_request'],['PLUGIN=abc/def'])
        self.assertEqual(json.loads(ajax_data['x02'][0])['query'],'dev')
        self.assertNotIn('SECRET_TEST_VALUE',''.join(events))
        self.assertIn('p_session_id=>42',sql[0])


class RuntimeTests(unittest.TestCase):
    def test_zero_exit_without_sqlcl_success_marker_fails(self):
        from env_runtime import Runtime
        runtime=Runtime()
        runtime._sqlcl='/bundled/sql'
        result=SimpleNamespace(returncode=0,stdout='APEXlang Compile Errors: bad property',stderr='')
        with patch('env_runtime.subprocess.run',return_value=result), self.assertRaises(RuntimeError):
            runtime.sql('apex validate -input source','Validation successful.')

    def test_export_refresh_preserves_bind_mount_directory(self):
        from env_runtime import promote_export
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp);source=root/'new';target=root/'canonical'
            source.mkdir();target.mkdir()
            (source/'application.apx').write_text('new verified export')
            (target/'old.apx').write_text('old source')
            inode=target.stat().st_ino
            promote_export(source,target,root/'rollback')
            self.assertEqual(target.stat().st_ino,inode)
            self.assertEqual((target/'application.apx').read_text(),'new verified export')
            self.assertFalse((target/'old.apx').exists())


class InstallerFlowTests(unittest.TestCase):
    def run_fixture(self, import_status=0, old_vsix=False):
        temp=tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root=Path(temp.name)
        skill=root/'skills/apex-gen-dev-ecosystem'
        shutil.copytree(SKILL,skill,ignore=shutil.ignore_patterns('__pycache__'))
        (root/'docs').mkdir()
        shutil.copyfile(ROOT/'docs/howto_work_with_playground.md',root/'docs/howto_work_with_playground.md')
        (root/'compose.yml').write_text('services: {}\n')
        env=skill/'env/env.playground'
        env.write_text('COMPOSE_PROJECT_NAME=fixture\nAPEX_VERSION=26.2\nAPEX_HOST_DIR=./workdir/downloads/apex/apex-26.2\nPLAYGROUND_PASSWORD=ChangeMe_VSCode_12345\nHOST_PORT=28181\nVSCODE_HOST_PORT=28443\nAPP_USER=GENDEV\n')
        downloads=root/'workdir/downloads'
        for sub in ('apex','onnx','vscode'):(downloads/sub).mkdir(parents=True)
        (downloads/'onnx/all_MiniLM_L12_v2.onnx').write_text('fixture')
        import platform
        arch='arm64' if platform.machine() in ('arm64','aarch64') else 'x64'
        version='26.2.1' if old_vsix else '26.3.0'
        (downloads/f'vscode/sql-developer-linux-{arch}-{version}.vsix').write_text('fixture')
        with zipfile.ZipFile(downloads/'apex/apex_26.2_en.zip','w') as archive:
            archive.writestr('apex/apexins.sql','fixture')
            archive.writestr('apex/images/apex_version.txt','Oracle APEX Version: 26.2\n')
        calls=root/'calls'
        (skill/'env/env_run_compose.sh').write_text(f'''if [ "${{1:-}}" = --apex-dir ]; then shift 2; fi
echo "$*" >> '{calls}'
case "$1" in
 ps) if [ "${{2:-}}" = -q ]; then echo abc123; else echo 'oraclefree ords vscode llama'; fi ;;
 exec) if [ "${{3:-}}" = oraclefree ]; then
   query=$(cat)
   case "$query" in
    *ACTIVE_VECTOR_POOL*) echo ACTIVE_VECTOR_POOL=134217728 ;;
    *CDB_VECTOR_MEMORY_SIZE*) printf '%s\\n' CDB_VECTOR_MEMORY_SIZE=134217728 PDB_VECTOR_MEMORY_SIZE=134217728 GENDEV_HNSW=GD_KNOWLEDGE_CHUNKS_HNSW:VALID GENDEV_SCHEMA=GENDEV:OPEN ;;
   esac
 fi ;;
esac
''')
        (skill/'env/env_wait_readiness.sh').write_text(f'echo "readiness-$1" >> "{calls}"\n')
        for filename,event in [('env/env_provision_apex_workspace.sh','workspace'),('apex/apex_import_application.sh','app-import'),('apex/apex_export_application.sh','export')]:
            status=import_status if event=='app-import' else 0
            (skill/filename).write_text(f'echo {event} >> "{calls}"\nexit {status}\n')
        for filename,event in [('apex_prepare_local_ai_service.py','ai-ready'),('apex_generate_application.py','source-generated')]:
            (skill/'apex'/filename).write_text(f'from pathlib import Path\np=Path({str(calls)!r})\np.write_text(p.read_text()+{event!r}+"\\n")\n')
        (skill/'vscode/vscode_download_sql_developer_vsix.sh').write_text(
            f'echo vsix-updated >> "{calls}"\necho fixture > "{downloads}/vscode/sql-developer-linux-{arch}-26.3.0.vsix"\n')
        binaries=root/'bin';binaries.mkdir()
        for name,body in [('docker','echo healthy'),('podman','echo healthy'),('podman-compose','exit 0'),('curl','echo 302'),('sleep','echo Unexpected-test-wait >&2; exit 1')]:
            p=binaries/name;p.write_text('#!/bin/sh\n'+body+'\n');p.chmod(0o755)
        result=subprocess.run(['sh',str(skill/'env/env_install_playground.sh')],text=True,capture_output=True,
                              env={**os.environ,'PATH':str(binaries)+os.pathsep+os.environ['PATH']},timeout=30)
        return result,calls.read_text() if calls.exists() else ''

    def test_missing_app_flow_uses_all_prescribed_phases_without_reset(self):
        result,calls=self.run_fixture()
        self.assertEqual(result.returncode,0,result.stdout+result.stderr)
        steps=['up -d oraclefree','up -d ords llama','workspace','up -d vscode',
               'ai-ready','source-generated','app-import','export']
        positions=[calls.index(step) for step in steps]
        self.assertEqual(positions,sorted(positions))
        self.assertNotIn('down ',calls)
        self.assertNotIn('restart oraclefree',calls)
        self.assertIn('100% · Complete',result.stdout)

    def test_failed_app_verification_stops_before_export_or_completion(self):
        result,calls=self.run_fixture(import_status=42)
        self.assertEqual(result.returncode,42,result.stdout+result.stderr)
        self.assertNotIn('\nexport\n',calls)
        self.assertNotIn('100% · Complete',result.stdout)

    def test_old_cached_vsix_does_not_skip_required_download(self):
        result,calls=self.run_fixture(old_vsix=True)
        self.assertEqual(result.returncode,0,result.stdout+result.stderr)
        self.assertLess(calls.index('vsix-updated'),calls.index('up -d oraclefree'))


class GuideTests(unittest.TestCase):
    def test_current_guide_renders_twice_without_losing_notes(self):
        with tempfile.TemporaryDirectory() as temp:
            output = Path(temp) / 'guide.md'
            args = ['python3', str(SKILL / 'env/env_render_playground_guide.py'),
                    str(ROOT / 'docs/howto_work_with_playground.md'), str(output),
                    str(SKILL / 'env/env.playground')]
            first = subprocess.run(args, text=True, capture_output=True)
            self.assertEqual(first.returncode, 0, first.stderr)
            output.write_text(output.read_text() + '\nMy local notes.\n')
            second = subprocess.run(args, text=True, capture_output=True)
            self.assertEqual(second.returncode, 0, second.stderr)
            self.assertIn('My local notes.', output.read_text())
            self.assertEqual(output.read_text().count('PLAYGROUND_LOGIN_DETAILS_START'), 1)
RESET = SKILL / "env/env_reset_playground.sh"
QUESTIONS = (
    "Delete old logs? [y/N]",
    "Really delete the local generated APEX app? [y/N]",
    "Delete downloads, including the APEX package? [y/N]",
)


class ResetTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.skill = self.root / "skills/apex-gen-dev-ecosystem"
        (self.skill / "env").mkdir(parents=True)
        shutil.copyfile(RESET, self.skill / "env" / RESET.name)
        (self.root / "compose.yml").write_text("services: {}\n")
        (self.skill / "env/env.playground").write_text("COMPOSE_PROJECT_NAME=test_playground\n")
        (self.skill / "env/env_resolve_apex_runtime_dir.sh").write_text("echo ./workdir/downloads/apex/apex-26.2\n")
        self.set_runtime_status(0)
        self.work = self.root / "workdir"
        for relative in (
            "logs/old.log", "logs/.hidden", "downloads/package.zip",
            "downloads/.hidden", "projects/apex-gendev-ecosystem/application.apx",
            "projects/other-app/keep.apx", "projects/sql_export/keep.sql",
            "projects/howto_work_with_playground.md",
        ):
            target = self.work / relative
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text("preserve unless selected\n")

    def set_runtime_status(self, status):
        (self.skill / "env/env_run_compose.sh").write_text(
            'printf "%s\\n" "$*" > "$(dirname "$0")/../../../runtime-call"\n'
            f'echo RUNTIME_RESET\nexit {status}\n'
        )

    def run_reset(self, answers):
        return subprocess.run(
            ["sh", str(self.skill / "env" / RESET.name)], input=answers,
            text=True, capture_output=True, timeout=10,
        )

    def test_independent_cleanup_choices(self):
        for logs, app, downloads in product((False, True), repeat=3):
            with self.subTest(logs=logs, app=app, downloads=downloads):
                # Every combination gets its own filesystem and fake runtime.
                case = ResetTests()
                case.setUp()
                try:
                    result = case.run_reset("\n".join("yes" if x else "no" for x in (logs, app, downloads)) + "\n")
                    self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                    positions = [result.stdout.index(q) for q in QUESTIONS]
                    self.assertEqual(positions, sorted(positions))
                    self.assertLess(positions[-1], result.stdout.index("RUNTIME_RESET"))
                    self.assertNotIn("type DELETE", result.stdout)
                    self.assertEqual((case.root / "runtime-call").read_text().strip(),
                                     "--apex-dir ./workdir/downloads/apex/apex-26.2 down --volumes --remove-orphans")
                    self.assertEqual((case.work / "logs/old.log").exists(), not logs)
                    self.assertEqual((case.work / "logs/.hidden").exists(), not logs)
                    self.assertEqual((case.work / "projects/apex-gendev-ecosystem").exists(), not app)
                    self.assertEqual((case.work / "downloads/package.zip").exists(), not downloads)
                    self.assertEqual((case.work / "downloads/.hidden").exists(), not downloads)
                    self.assertEqual(len(list((case.work / "logs").glob("reset-*.log"))), 1)
                    for keep in ("projects/other-app/keep.apx", "projects/sql_export/keep.sql",
                                 "projects/howto_work_with_playground.md"):
                        self.assertTrue((case.work / keep).is_file())
                finally:
                    case.doCleanups()

    def test_empty_answers_keep_all_local_files(self):
        result = self.run_reset("\n\n\n")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertTrue((self.root / "runtime-call").exists())
        self.assertTrue((self.work / "logs/old.log").exists())
        self.assertTrue((self.work / "projects/apex-gendev-ecosystem/application.apx").exists())
        self.assertTrue((self.work / "downloads/package.zip").exists())

    def test_incomplete_answers_do_not_reset_or_delete(self):
        result = self.run_reset("yes\nyes\n")
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse((self.root / "runtime-call").exists())
        self.assertTrue((self.work / "logs/old.log").exists())
        self.assertTrue((self.work / "projects/apex-gendev-ecosystem/application.apx").exists())

    def test_runtime_failure_preserves_local_files(self):
        self.set_runtime_status(7)
        result = self.run_reset("yes\nyes\nyes\n")
        self.assertEqual(result.returncode, 7, result.stdout + result.stderr)
        self.assertTrue((self.work / "logs/old.log").exists())
        self.assertTrue((self.work / "projects/apex-gendev-ecosystem/application.apx").exists())
        self.assertTrue((self.work / "downloads/package.zip").exists())

    def test_symlinked_projects_are_rejected(self):
        (self.work / "projects").rename(self.work / "saved-projects")
        (self.work / "projects").symlink_to(self.work / "saved-projects", target_is_directory=True)
        result = self.run_reset("yes\nyes\nyes\n")
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse((self.root / "runtime-call").exists())
        self.assertTrue((self.work / "saved-projects/apex-gendev-ecosystem/application.apx").exists())

    def test_invalid_input_is_reprompted(self):
        result = self.run_reset("maybe\nY\nN\nnO\n")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("Please answer yes or no.", result.stdout)
        self.assertFalse((self.work / "logs/old.log").exists())
        self.assertTrue((self.work / "projects/apex-gendev-ecosystem/application.apx").exists())
        self.assertTrue((self.work / "downloads/package.zip").exists())

    def test_symlinked_app_is_rejected(self):
        app = self.work / "projects/apex-gendev-ecosystem"
        app.rename(app.with_name("saved-app"))
        app.symlink_to(app.with_name("saved-app"), target_is_directory=True)
        result = self.run_reset("yes\nyes\nyes\n")
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse((self.root / "runtime-call").exists())
        self.assertTrue((app.with_name("saved-app") / "application.apx").exists())

    def test_missing_app_and_downloads_do_not_prevent_reset(self):
        shutil.rmtree(self.work / "projects/apex-gendev-ecosystem")
        shutil.rmtree(self.work / "downloads")
        result = self.run_reset("no\nyes\nyes\n")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertTrue((self.root / "runtime-call").exists())
        self.assertTrue((self.work / "projects/other-app/keep.apx").exists())



if __name__ == '__main__':
    unittest.main()
