"""Build the canonical app from a SQLcl starter and the maintained specification."""
from pathlib import Path
import argparse
import re
import shutil
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'env'))
from env_runtime import APP, PROJECTS, ROOT, Runtime, container_path
from apex_prepare_local_ai_service import service_source

SPEC = Path(__file__).with_name('apex_application_spec.md')


def generation_resources():
    """Locate the checked-in inputs needed to generate the canonical app."""
    icons = [ROOT / 'images/apex-app/icons' / name for name in (
        'app-icon-144-rounded.png', 'app-icon-192.png',
        'app-icon-256-rounded.png', 'app-icon-32.png', 'app-icon-512.png')]
    resources = {'supporting_sql': SPEC.parent.parent / 'db/apex_supporting_objects.sql',
                 'artwork': ROOT / 'images/gendevrealms-modern.png',
                 'logo': ROOT / 'images/apex-app/apex-gendev-ecosystem-logo.png',
                 'icons': icons}
    for path in [resources['supporting_sql'], resources['artwork'], resources['logo'], *icons]:
        if not path.is_file():
            raise ValueError('Missing generation resource: ' + str(path))
    return resources


class Object(dict):
    """An APEXlang complex property, rather than a property group."""


class Html(str):
    pass


class Css(str):
    pass


class Plsql(str):
    """A multiline PL/SQL component source block."""


def fields(values, indent=4):
    lines = []
    pad = ' ' * indent
    for key, value in values.items():
        if isinstance(value, (Html, Css)):
            lines += [pad + key + ':', pad + ('    ```css' if isinstance(value, Css) else '    ```html')]
            lines += [pad + '    ' + line for line in value.splitlines()]
            lines += [pad + '    ```']
        elif isinstance(value, Plsql):
            lines += [pad + key + ':', pad + ('    ```sql' if key == 'sqlQuery' else '    ```plsql')]
            lines += [pad + '    ' + line for line in value.splitlines()]
            lines += [pad + '    ```']
        elif isinstance(value, dict):
            lines += [pad + key + (': {' if isinstance(value, Object) else ' {')]
            lines += fields(value, indent + 4)
            lines += [pad + '}']
        elif isinstance(value, list):
            lines += [pad + key + ': ['] + [pad + '    ' + str(x) for x in value] + [pad + ']']
        else:
            value = str(value).lower() if isinstance(value, bool) else str(value)
            lines += [pad + key + ': ' + value]
    return lines


def component(kind, name, values, children=()):
    lines = [f'{kind} {name} (', *fields(values)]
    for child in children:
        lines += [''] + ['    ' + line if line else '' for line in child.splitlines()]
    return '\n'.join([*lines, ')', ''])


def build_source(root):
    """Author application-specific components into an official SQLcl starter."""
    from apex_build_source import build_source as author
    root = Path(root)
    if not (root/'pages/p09999-login.apx').is_file():
        raise ValueError('An official SQLcl starter with its native login page is required')
    author(root, component, Object, Html, Css, Plsql, generation_resources(), service_source)
    theme = root/'shared-components/themes/universal-theme/theme.apx'
    text, count = re.subn(r'currentThemeStyle: [^\n]+', 'currentThemeStyle: @/iris', theme.read_text())
    if count != 1:
        raise ValueError('SQLcl starter theme style was not found exactly once')
    text, count = re.subn(r'baseTheme: [^\n]+', 'baseTheme: ut-26.2', text)
    if count != 1:
        raise ValueError('SQLcl starter base theme was not found exactly once')
    theme.write_text(text)


def generate(runtime, validate_only=False):
    """Build in a temporary starter and promote only after validation."""
    from apex_verify_application import verify_source
    if not validate_only and (APP/'application.apx').is_file():
        try:
            verify_source(APP)
        except (ValueError, KeyError, OSError) as exc:
            raise ValueError(
                'Existing APEXlang source was preserved. Reconcile the reported '
                'difference with the app specification and rerun setup; '
                f'a database reset is not required. Details: {exc}'
            ) from exc
        runtime.event('app-source-verified | existing canonical source retained')
        return
    if not validate_only and APP.exists() and any(APP.iterdir()):
        raise ValueError('Canonical source directory is not empty; existing files preserved')
    PROJECTS.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='.app-generation-',dir=PROJECTS) as temp:
        stage = Path(temp)
        runtime.sql(f'apex generate -name "APEX GenDev Ecosystem" -dir {container_path(stage)} -workspace GENDEV')
        manifests=list(stage.rglob('application.apx'))
        if len(manifests)!=1:
            raise ValueError('SQLcl did not generate exactly one starter')
        source=manifests[0].parent
        build_source(source)
        verify_source(source)
        runtime.sql(f'apex validate -input {container_path(source)}', 'Validation successful.')
        if not validate_only:
            APP.mkdir(parents=True, exist_ok=True)
            shutil.copytree(source,APP,dirs_exist_ok=True)
    runtime.event('GENERATED_APP_VALIDATED' if validate_only else 'app-source-generated')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--validate-only',action='store_true')
    parser.add_argument('--log')
    args = parser.parse_args()
    try:
        generate(Runtime(args.log), args.validate_only)
    except Exception as exc:
        print(str(exc),file=sys.stderr)
        sys.exit(1)
