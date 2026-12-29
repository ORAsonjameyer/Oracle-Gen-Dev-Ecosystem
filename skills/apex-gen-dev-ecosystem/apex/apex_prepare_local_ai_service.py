"""Verify the local model and prepare the supported joint workspace-service/app import."""
from pathlib import Path
import argparse
import json
import re
import sys
import time

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'env'))
from env_runtime import Runtime, MODEL


def service_source():
    return f'''genAIService LOCAL_QWEN (
    name: Local Qwen Playground
    provider: genericOpenaiApiCompatible
    endpointUrl {{
        url: http://llama:8080/v1
    }}
    appBuilder {{
        usedByAppBuilder: true
        defaultForNewApps: false
    }}
    advanced {{
        modelName: {MODEL}
        serverTimeout: 120
        providerApi: responses
    }}
)
'''


def openai_service_sources(model):
    """Return APEXlang definitions only; the API secret is never source code."""
    if not re.fullmatch(r'[A-Za-z0-9][A-Za-z0-9._-]{0,254}', model):
        raise ValueError('Invalid OpenAI model identifier')
    credential = '''webCredential OPENAI_API_KEY (
    name: OpenAI API Key
    type: httpHeader
    authentication {
        credentialName: Authorization
    }
)
'''
    service = f'''genAIService EXTERNAL_OPENAI (
    name: OpenAI Playground
    provider: openai
    endpointUrl {{
        url: https://api.openai.com/v1
    }}
    authentication {{
        credentials: @OPENAI_API_KEY
    }}
    appBuilder {{
        usedByAppBuilder: true
        defaultForNewApps: false
    }}
    advanced {{
        modelName: {model}
        serverTimeout: 120
        providerApi: responses
    }}
)
'''
    return credential, service


SERVICE_CHECK = f'''
DECLARE n NUMBER;
BEGIN
 SELECT COUNT(*) INTO n FROM apex_workspace_ai_services
 WHERE workspace='GENDEV' AND remote_server_static_id='LOCAL_QWEN'
 AND base_url='http://llama:8080/v1' AND provider_type_code='GENERIC_OPENAI'
 AND provider_api_code='RESPONSES' AND model_name='{MODEL}'
 AND is_default_for_new_apps='No';
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20030,'Local AI workspace service does not match the Qwen contract'); END IF;
 DBMS_OUTPUT.PUT_LINE('LOCAL_QWEN_SERVICE_VERIFIED');
END;
/
'''


def wait_model(runtime, timeout=5400):
    started = time.monotonic()
    last_log = -30
    while True:
        route = '/health'
        try:
            probe = ('exec', '-T', 'oraclefree', 'curl', '--noproxy', 'llama', '-fsS', '--max-time', '15')
            runtime.compose(*probe, f'http://llama:8080{route}')
            route = '/v1/models'
            data = json.loads(runtime.compose(*probe, f'http://llama:8080{route}'))
            if MODEL in [item.get('id') for item in data.get('data', [])]:
                runtime.event('qwen-ready | configured model API verified from database container')
                return
            state = f'{route} did not list the configured model'
        except RuntimeError as error:
            http_error = re.search(r'returned error: (\d{3})\b', str(error))
            curl_error = re.search(r'curl: \((\d+)\)', str(error))
            if http_error:
                state = f'{route} returned HTTP {http_error[1]}'
            elif curl_error:
                state = f'{route} probe failed with curl exit {curl_error[1]}'
            else:
                state = f'{route} probe failed in Compose'
        except ValueError:
            state = f'{route} returned invalid JSON'
        elapsed = int(time.monotonic() - started)
        if elapsed - last_log >= 30:
            runtime.event(f'qwen-wait | elapsed={elapsed}s | {state}')
            last_log = elapsed
        if elapsed >= timeout:
            raise RuntimeError(f'Local model API did not become ready before timeout ({state})')
        time.sleep(10)


def provision(runtime):
    wait_model(runtime)
    output = runtime.sql("""
DECLARE n NUMBER;
BEGIN
 SELECT COUNT(*) INTO n FROM apex_workspace_ai_services
 WHERE workspace='GENDEV' AND remote_server_static_id='LOCAL_QWEN';
 DBMS_OUTPUT.PUT_LINE(CASE WHEN n=0 THEN 'QWEN_SERVICE_PENDING_IMPORT' ELSE 'QWEN_SERVICE_EXISTS' END);
END;
/
""")
    if 'QWEN_SERVICE_PENDING_IMPORT' in output:
        runtime.event('qwen-service-pending | fresh workspace: service and app will be imported together; post-import checks are mandatory')
    elif 'QWEN_SERVICE_EXISTS' in output:
        runtime.sql(SERVICE_CHECK, 'LOCAL_QWEN_SERVICE_VERIFIED')
        runtime.event('qwen-service-ready | existing workspace service configuration verified')
    else:
        raise RuntimeError('Could not determine the Qwen workspace service state')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--log')
    parser.add_argument('--wait-only', action='store_true',
                        help='Check model readiness from the database container before workspace setup.')
    args = parser.parse_args()
    try:
        runtime = Runtime(args.log)
        if args.wait_only:
            wait_model(runtime)
        else:
            provision(runtime)
    except Exception as exc:
        print(str(exc), file=sys.stderr)
        sys.exit(1)
