"""Fixed project paths and bundled SQLcl access for installer helpers."""
from pathlib import Path
import os
import re
import subprocess
import shutil

SKILL_DIR = Path(__file__).resolve().parents[1]
SOURCE_ROOT = SKILL_DIR.parent.parent
ROOT = Path(os.environ.get('APEX_GENDEV_INSTALL_ROOT') or SOURCE_ROOT).resolve()
PROJECTS = ROOT / 'workdir/projects'
APP = PROJECTS / 'apex-gendev-ecosystem'
MODEL = 'ibm-granite/granite-4.1-3b-GGUF:Q4_K_M'


def read_env():
    values = {}
    for line in (ROOT / 'env.playground').read_text().splitlines():
        if line.strip() and not line.lstrip().startswith('#') and '=' in line:
            key, value = line.split('=', 1)
            values[key.strip()] = value.strip().strip('\"\'')
    return values


class Runtime:
    def __init__(self, log=None):
        for path in (ROOT/'workdir', PROJECTS, APP, ROOT/'workdir/downloads',
                     ROOT/'workdir/downloads/apex', ROOT/'workdir/downloads/onnx', ROOT/'workdir/downloads/vscode'):
            if path.is_symlink():
                raise ValueError('Refusing symlinked playground path: '+str(path))
        self.log = log
        self._sqlcl = None

    def compose(self, *args, timeout=180):
        result = subprocess.run(['sh', str(SKILL_DIR / 'env/env_run_compose.sh'), *args],
                                cwd=ROOT, capture_output=True, text=True, timeout=timeout)
        if result.returncode:
            raise RuntimeError('Project Compose command failed: ' + result.stderr.strip()[:800])
        return result.stdout

    def event(self, message):
        print(message, flush=True)
        if self.log:
            subprocess.run(['sh', str(SKILL_DIR / 'env/env_log_event.sh'), 'append', str(self.log), message],
                           cwd=ROOT, check=True, stdout=subprocess.DEVNULL)

    def sql(self, script, marker=None):
        if self._sqlcl is None:
            self._sqlcl = self.compose('exec', '-T', 'vscode', 'sh', '/usr/local/bin/resolve_sqlcl.sh').strip()
        prefix = ('WHENEVER OSERROR EXIT FAILURE\nWHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK\n'
                  'SET DEFINE OFF\nSET SQLBLANKLINES ON\nSET SERVEROUTPUT ON\n'
                  'SET FEEDBACK OFF\nSET HEADING OFF\nSET PAGESIZE 0\nSET LINESIZE 32767\n')
        result = subprocess.run(
            ['sh', str(SKILL_DIR / 'env/env_run_compose.sh'), 'exec', '-T', 'vscode', self._sqlcl,
             '-L', '-S', '-name', 'GENDEV Playground'], cwd=ROOT, input=prefix + script + '\nEXIT\n',
            text=True, capture_output=True, timeout=600)
        output = result.stdout + result.stderr
        if result.returncode or (marker and not re.search(r'^' + re.escape(marker) + r'\s*$', output, re.M)):
            # SQL passed here contains only public metadata and no credentials.
            raise RuntimeError('Bundled SQLcl check failed:\n' + output[:6000])
        return output


def container_path(path):
    return '/home/coder/project/' + Path(path).resolve().relative_to(PROJECTS.resolve()).as_posix()


def promote_export(source, target, backup):
    """Refresh contents with rollback while retaining the bind-mounted root inode."""
    source, target, backup = map(Path,(source,target,backup))
    if source.is_symlink() or target.is_symlink():
        raise ValueError('App export source and target must not be symlinks')
    target.mkdir(parents=True,exist_ok=True)
    shutil.copytree(target,backup)

    def replace_contents(directory):
        for child in target.iterdir():
            if child.is_dir() and not child.is_symlink():
                shutil.rmtree(child)
            else:
                child.unlink()
        shutil.copytree(directory,target,dirs_exist_ok=True)

    try:
        replace_contents(source)
    except Exception:
        replace_contents(backup)
        raise
