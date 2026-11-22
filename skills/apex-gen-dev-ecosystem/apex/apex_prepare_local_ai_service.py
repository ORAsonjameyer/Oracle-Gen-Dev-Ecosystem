"""Verify Compose Granite and prepare the supported joint workspace-service/app import."""
from pathlib import Path
import argparse
import json
import sys
import time

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'env'))
from env_runtime import Runtime, MODEL


def service_source():
    return f'''genAIService LOCAL_GRANITE (
    name: Local Granite Playground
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


SERVICE_CHECK = f'''
DECLARE n NUMBER;
BEGIN
 SELECT COUNT(*) INTO n FROM apex_workspace_ai_services
 WHERE workspace='GENDEV' AND remote_server_static_id='LOCAL_GRANITE'
 AND base_url='http://llama:8080/v1' AND provider_type_code='GENERIC_OPENAI'
 AND provider_api_code='RESPONSES' AND model_name='{MODEL}'
 AND is_default_for_new_apps='No';
 IF n<>1 THEN RAISE_APPLICATION_ERROR(-20030,'Local Granite workspace service does not match the contract'); END IF;
 DBMS_OUTPUT.PUT_LINE('LOCAL_GRANITE_SERVICE_VERIFIED');
END;
/
'''


def wait_model(runtime, timeout=1800):
    started = time.monotonic()
    last_log = -30
    while True:
        try:
            probe = ('exec', '-T', 'oraclefree', 'curl', '-fsS', '--max-time', '15')
            runtime.compose(*probe, 'http://llama:8080/health')
            data = json.loads(runtime.compose(*probe, 'http://llama:8080/v1/models'))
            if MODEL in [item.get('id') for item in data.get('data', [])]:
                runtime.event('granite-ready | configured model API verified from database container')
                return
        except (RuntimeError, ValueError):
            pass
        elapsed = int(time.monotonic() - started)
        if elapsed - last_log >= 30:
            runtime.event(f'granite-wait | elapsed={elapsed}s | model loading or downloading')
            last_log = elapsed
        if elapsed >= timeout:
            raise RuntimeError('Granite model API did not become ready before timeout')
        time.sleep(10)


def provision(runtime):
    wait_model(runtime)
    output = runtime.sql("""
DECLARE n NUMBER;
BEGIN
 SELECT COUNT(*) INTO n FROM apex_workspace_ai_services
 WHERE workspace='GENDEV' AND remote_server_static_id='LOCAL_GRANITE';
 DBMS_OUTPUT.PUT_LINE(CASE WHEN n=0 THEN 'GRANITE_SERVICE_PENDING_IMPORT' ELSE 'GRANITE_SERVICE_EXISTS' END);
END;
/
""")
    if 'GRANITE_SERVICE_PENDING_IMPORT' in output:
        runtime.event('granite-service-pending | fresh workspace: service and app will be imported together; post-import checks are mandatory')
    elif 'GRANITE_SERVICE_EXISTS' in output:
        runtime.sql(SERVICE_CHECK, 'LOCAL_GRANITE_SERVICE_VERIFIED')
        runtime.event('granite-service-ready | existing workspace service configuration verified')
    else:
        raise RuntimeError('Could not determine the Granite workspace service state')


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
