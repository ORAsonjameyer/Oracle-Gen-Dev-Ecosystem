"""The provider probe must not consume SQL passed to compose exec."""
from pathlib import Path
import os
import subprocess
import tempfile
import unittest

SKILL=Path(__file__).resolve().parents[1]
ROOT=SKILL.parents[1]

class ComposeStdinTests(unittest.TestCase):
    def test_docker_version_probe_does_not_read_sql(self):
        with tempfile.TemporaryDirectory() as temp:
            root=Path(temp); skill=root/'skills/apex-gen-dev-ecosystem/env'; skill.mkdir(parents=True)
            for name in ('env_run_compose.sh','env_resolve_apex_runtime_dir.sh'):
                (skill/name).write_text((SKILL/'env'/name).read_text())
            (skill/'env.playground').write_text('COMPOSE_PROJECT_NAME=fixture\n')
            (root/'compose.yml').write_text('services: {}\n')
            bins=root/'bin';bins.mkdir()
            docker=bins/'docker'
            docker.write_text('#!/bin/sh\nif [ "$1 $2" = "compose version" ]; then cat >/dev/null; exit 0; fi\ncat\n')
            docker.chmod(0o755)
            env={**os.environ,'PATH':str(bins)+':/usr/bin:/bin'}
            result=subprocess.run(['sh',str(skill/'env_run_compose.sh'),'--apex-dir','./workdir/downloads/apex/apex-26.2','exec','-T','oraclefree','sqlplus'],input='SENTINEL_SQL\n',text=True,capture_output=True,env=env)
            self.assertEqual(result.returncode,0,result.stderr)
            self.assertEqual(result.stdout,'SENTINEL_SQL\n')
