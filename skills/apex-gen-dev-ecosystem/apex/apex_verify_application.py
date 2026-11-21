"""Verify source, public APEX metadata, and the authenticated native Search region."""
from html.parser import HTMLParser
from http.cookiejar import CookieJar
from pathlib import Path
from urllib.parse import urlencode, urljoin, urlsplit
from urllib.request import HTTPCookieProcessor, ProxyHandler, Request, build_opener
import argparse
import json
import re
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'env'))
from env_runtime import APP, MODEL, Runtime, read_env


PAGE_INTROS = {
    1: ('about-app', 'Sample documents are already prepared'),
    2: ('about-this-page', 'split the documents into passages'),
    3: ('document-upload-guide', 'Give the document a title'),
    6: ('vector-search-guide', 'finds passages by meaning'),
    7: ('rag-introduction', 'uses them to draft an answer'),
    8: ('ords-rag-overview', 'ORDS is the service that retrieves'),
    9999: ('login-guide', 'from your setup guide'),
}


def verify_source(root=APP):
    """Check the canonical source contract without modifying the application."""
    from apex_source_contract import parse, check_fields
    root = Path(root)
    def document(relative, component):
        path = root / relative
        if not path.resolve().is_relative_to(root.resolve()):
            raise ValueError('APEX source file resolves outside the app directory')
        return parse(path.read_text())[component]
    app = document('application.apx', 'app:APEX-GENDEV-ECOSYSTEM')
    check_fields(app, {'name':'APEX GenDev Ecosystem',
        'authentication/scheme':'@oracle-apex-accounts', 'userInterface/globalPage':0,
        'navigation/homeUrl/page':1, 'navigation/loginUrl/page':'LOGIN',
        'genAI/service':'@LOCAL_GRANITE', 'runtime/allowFeedback':True,
        'navigationMenu/list':'@navigation-menu', 'navigationBar/list':'@navigation-bar',
        'userInterface/addBuiltWithApexToFooter':False,
        'appFormatMasks/date':'DS','appFormatMasks/timestamp':'DS',
        'appFormatMasks/timestampTimeZone':'DS'})
    deployment = json.loads((root/'deployments/default.json').read_text())
    check_fields(deployment, {'workspace/name':'GENDEV','app/id':100,'app/runtime/debugging':True})
    pages = [(0,'global-page','Global Page'),(1,'home','Home'),
             (2,'knowledge-sources','Knowledge Sources'),(3,'insert-knowledge-document','Insert Knowledge Document'),
             (6,'vector-search','Vector Search'),(7,'rag-search','RAG Search'),(8,'ords-rag','ORDS RAG'),(9999,'login','Login Page')]
    docs = {}
    for number, slug, name in pages:
        page = document(f'pages/p{number:05d}-{slug}.apx',f'page:{number}')
        check_fields(page, {'name':name})
        docs[number] = page
    for number, (region, expected_text) in PAGE_INTROS.items():
        intro = docs[number].get('region:' + region, {}).get('source', {}).get('htmlCode', '')
        if expected_text not in intro:
            raise ValueError(f'Page {number} is missing its beginner introduction')
    for number, alias in [(1,'HOME'),(2,'KNOWLEDGE-SOURCES'),(3,'INSERT-KNOWLEDGE-DOCUMENT'),
                          (6,'VECTOR-SEARCH'),(7,'RAG-SEARCH'),(8,'ORDS-RAG')]:
        check_fields(docs[number], {'alias':alias})
    for item,kind in [('P9999_USERNAME','textField'),('P9999_PASSWORD','password'),('P9999_REMEMBER','checkbox')]:
        check_fields(docs[9999]['pageItem:'+item], {'type':kind})
    check_fields(docs[2]['region:knowledge-sources'], {'type':'classicReport','source/tableName':'DOCUMENTATION_TAB'})
    chunk_button=docs[2]['button:chunk-and-vectorise_1']
    check_fields(chunk_button, {'layout/region':'@knowledge-sources','layout/slot':'edit'})
    chunk_action=chunk_button['triggerAction:native-execute-plsql-code']
    check_fields(chunk_action, {'action':'executeServerSideCode','settings/showProcessing':True})
    chunk_code=chunk_action['settings']['plsqlCode'].lower()
    if 'documentation_chunker.rebuild_all' not in chunk_code or "'all_minilm_l12_v2'" not in chunk_code:
        raise ValueError('Knowledge Sources must rebuild chunks using the configured ONNX model')
    for column in ('DOCUMENT_TITLE','DOCUMENT_HASH','FILENAME','ID'):
        if 'column:'+column not in docs[2]['region:knowledge-sources']:
            raise ValueError('Knowledge Sources report is missing column '+column)
    check_fields(docs[3]['region:insert-knowledge-document'], {'type':'form','source/tableName':'DOCUMENTATION_TAB'})
    for button, action, condition in [('create','insert','itemIsNull'),('save','update','itemIsNotNull'),('delete','delete','itemIsNotNull')]:
        check_fields(docs[3]['button:'+button], {'behavior/databaseAction':action, 'serverSideCondition/type':condition, 'serverSideCondition/item':'P3_ID'})
    check_fields(docs[3]['process:initialize-form-insert-knowledge-document'], {'type':'formInitialization','execution/point':'beforeHeader'})
    check_fields(docs[3]['process:close-dialog'], {'type':'closeDialog'})
    for item, column, datatype in [('P3_ID','ID','number'),('P3_DOCUMENT_TITLE','DOCUMENT_TITLE','varchar2'),('P3_DOCUMENT_HASH','DOCUMENT_HASH','varchar2'),('P3_FILENAME','FILENAME','varchar2'),('P3_MIME_TYPE','MIME_TYPE','varchar2'),('P3_UPDATED_AT','UPDATED_AT','date'),('P3_DATA','DATA','blob')]:
        check_fields(docs[3]['pageItem:'+item], {'source/formRegion':'@insert-knowledge-document','source/column':column,'source/dataType':datatype})
    check_fields(docs[3]['pageItem:P3_DATA'], {'type':'fileUpload','storage/mimeTypeColumn':'MIME_TYPE','storage/filenameColumn':'FILENAME','storage/bobLastUpdatedColumn':'UPDATED_AT'})
    check_fields(docs[3]['pageItem:P3_ID'], {'source/primaryKey':True,'security/sessionStateProtection':'checksumRequiredSessionLevel'})
    check_fields(docs[3]['process:process-form-insert-knowledge-document'], {'type':'formAutoRowProcessing','formRegion':'@insert-knowledge-document'})
    hashcode=docs[3]['process:append-hash']['source']['plsqlCode'].lower()
    if 'dbms_crypto.hash' not in hashcode or 'dbms_crypto.hash_sh256' not in hashcode or ':p3_id' not in hashcode:
        raise ValueError('Document form must compute the uploaded document hash')
    check_fields(docs[6]['region:search-results'], {'type':'search','settings/searchPageItem':'P6_SEARCH','settings/searchAsYouType':False})
    check_fields(docs[6]['region:search-results']['searchSource:vector-search'], {'searchConfig':'@vector-search'})
    search_region=docs[6]['region:search-results']
    if search_region.get('appearance',{}).get('customLayout',False) or search_region['searchSource:vector-search'].get('useAsInitialResult',False):
        raise ValueError('Vector Search must retain native layout and not use initial results')
    check_fields(docs[6]['pageItem:P6_SEARCH'], {'layout/region':'@search-results','layout/slot':'searchField','settings/subtype':'search','appearance/valuePlaceholder':'Search...','appearance/icon':'fa-search'})
    check_fields(docs[1]['region:apex-gendev-ecosystem'], {'image/fileUrl':'#APP_FILES#icons/app-icon-512.png'})
    for number, (region, _) in PAGE_INTROS.items():
        if number != 9999:
            check_fields(docs[number]['region:' + region], {'appearance/template':'@/standard'})
        for key, component in docs[number].items():
            if key.startswith('region:') and component.get('image', {}).get('fileUrl') == '#APP_FILES#icons/app-icon-512.png':
                if (number, key) != (1, 'region:apex-gendev-ecosystem'):
                    raise ValueError(f'Unexpected playground logo on page {number}')
    check_fields(docs[7]['button:start-rag-chat_1'], {'layout/region':'@rag-actions','layout/slot':'regionBody'})
    check_fields(docs[7]['button:start-rag-chat_1']['triggerAction:show-inline-rag-assistant'],
                 {'action':'showAiAssistant','genAI/agent':'@rag-example','appearance/displayAs':'inline','appearance/containerSelector':'.rag-chat-container'})
    check_fields(docs[8]['pageItem:P8_QUESTION'], {'type':'textarea','validation/valueRequired':True})
    check_fields(docs[8]['process:generate-ords-rag-answer'], {'type':'executeCode'})
    ords_code = docs[8]['process:generate-ords-rag-answer']['source']['plsqlCode'].lower()
    for required in ('apex_web_service.make_rest_request', 'ords_rag', 'json_table', 'apex_ai.generate'):
        if required not in ords_code:
            raise ValueError('ORDS RAG page missing required behavior: '+required)
    config = document('shared-components/search-configs/vector-search.apx','searchConfig:vector-search')
    check_fields(config, {'name':'Vector-Search','type':'vector','source/tableName':'KNOWLEDGE_SEARCH',
        'vectorAttributes/provider':'@LOCAL_ONNX_EMBEDDINGS','vectorAttributes/columnName':'CHUNK_EMBEDDING',
        'columnMapping/primaryKey1Column':'CHUNK_ID','columnMapping/titleColumn':'DOCUMENT_TITLE',
        'columnMapping/descriptionColumn':'CHUNK_DATA','performance/maxRowsToReturn':10})
    if config.get('source',{}).get('sqlQuery') or config.get('source',{}).get('type','tableView') != 'tableView':
        raise ValueError('Vector Search must directly reference KNOWLEDGE_SEARCH')
    provider = document('workspace-components/vector-providers/LOCAL-ONNX-EMBEDDINGS.apx','vectorProvider:LOCAL_ONNX_EMBEDDINGS')
    check_fields(provider, {'type':'databaseOnnxModel','localEmbedding/modelName':'GENDEV.ALL_MINILM_L12_V2'})
    service = document('workspace-components/generative-ai-services/LOCAL-GRANITE.apx','genAIService:LOCAL_GRANITE')
    check_fields(service, {'provider':'genericOpenaiApiCompatible', 'endpointUrl/url':'http://llama:8080/v1',
        'appBuilder/usedByAppBuilder':True, 'appBuilder/defaultForNewApps':False,
        'advanced/modelName':MODEL,'advanced/serverTimeout':120,'advanced/providerApi':'responses'})
    agent = document('shared-components/ai-agents/rag-example.apx','aiAgent:rag-example')
    check_fields(agent, {'genAI/service':'@LOCAL_GRANITE', 'genAI/systemPrompt':'Answer using the retrieved passages; if they do not support an answer, say so'})
    tool = agent['tool:retrieval']
    check_fields(tool, {'type':'retrieveData','executionPoint':'onDemand'})
    if 'parameter:SEARCH_TEXT' not in tool:
        raise ValueError('RAG retrieval tool must accept SEARCH_TEXT')
    query=' '.join(tool['settings']['sqlQuery'].lower().split())
    for part in ("'vector-search'", ':search_text', 'apex_search.search', 'substr(description, 1, 500)', 'order by', 'distance', 'fetch first 5 rows only'):
        if part not in query:
            raise ValueError('RAG retrieval query is missing required behavior: '+part)
    menu = document('shared-components/lists/navigation-menu.apx','list:navigation-menu')
    for slug, label, number, icon, seq in [('home','Home',1,'fa-home',10),('knowledge-sources','Knowledge Sources',2,'fa-table',20),('vector-search','Vector Search',6,'fa-search',30),('rag-search','RAG Search',7,'fa-comments',40),('ords-rag','ORDS RAG',8,'fa-cloud',50)]:
        check_fields(menu['entry:'+slug],{'label':label,'link/target/page':number,'icon/imageIconCssClasses':icon,'layout/sequence':seq})
    theme = document('shared-components/themes/universal-theme/theme.apx','theme:universal-theme')
    check_fields(theme, {'themeNumber':42,'baseTheme':'ut-26.2','style/currentThemeStyle':'@/iris'})
    from apex_generate_application import generation_resources
    resources = generation_resources()
    assets = {'images/gendevrealms-modern.png':resources['artwork'],
              'images/apex-gendev-ecosystem-logo.png':resources['logo']}
    assets.update({'icons/'+path.name:path for path in resources['icons']})
    for name, original in assets.items():
        target = root/'shared-components/static-files'/name
        if not target.resolve().is_relative_to(root.resolve()) or not target.is_file() or target.read_bytes() != original.read_bytes():
            raise ValueError('Application static image missing or changed: '+name)
    sql = (root/'supporting-objects/install-scripts/install.sql').read_text()
    expected = (Path(__file__).resolve().parents[1]/'db/apex_supporting_objects.sql').read_text()
    if sql.rstrip() != expected.rstrip():
        raise ValueError('Supporting-object SQL differs from the tracked specification')
    sql = sql.lower()
    for required in ('create table documentation_tab','create table doc_chunks',
                     'create or replace package documentation_chunker', 'create view knowledge_search',
                     'savepoint doc_chunks_rebuild'):
        if required not in sql:
            raise ValueError('Supporting-object script missing '+required)


def metadata_sql():
    """Return read-only public metadata checks for the app 100 contract."""
    checks = [
      ("SELECT COUNT(*) INTO n FROM apex_applications WHERE application_id=100 AND workspace='GENDEV' AND owner='GENDEV' AND application_name='APEX GenDev Ecosystem' AND alias='APEX-GENDEV-ECOSYSTEM' AND debugging='Allowed' AND global_page_id=0",1,'application identity'),
      ("SELECT COUNT(*) INTO n FROM apex_application_pages WHERE application_id=100 AND page_id IN (0,1,2,3,6,7,8,9999)",8,'application pages'),
      *((
          f"SELECT COUNT(*) INTO n FROM apex_application_page_regions WHERE application_id=100 AND page_id={number} "
          f"AND region_static_id='{region}' AND INSTR(region_source,'{intro}')>0",
          1, f'beginner introduction on page {number}',
      ) for number, (region, intro) in PAGE_INTROS.items()),
      ("SELECT COUNT(*) INTO n FROM apex_application_pages WHERE application_id=100 AND ((page_id=2 AND page_alias='KNOWLEDGE-SOURCES') OR (page_id=3 AND page_alias='INSERT-KNOWLEDGE-DOCUMENT') OR (page_id=6 AND page_alias='VECTOR-SEARCH') OR (page_id=7 AND page_alias='RAG-SEARCH') OR (page_id=8 AND page_alias='ORDS-RAG'))",5,'page aliases'),
      ("SELECT COUNT(*) INTO n FROM apex_application_list_entries WHERE application_id=100 AND list_name='Navigation Menu' AND ((display_sequence=10 AND entry_text='Home') OR (display_sequence=20 AND entry_text='Knowledge Sources') OR (display_sequence=30 AND entry_text='Vector Search') OR (display_sequence=40 AND entry_text='RAG Search') OR (display_sequence=50 AND entry_text='ORDS RAG'))",5,'navigation entries'),
      ("SELECT COUNT(*) INTO n FROM apex_application_page_items WHERE application_id=100 AND page_id=6 AND item_name='P6_SEARCH'",1,'search page item'),
      ("SELECT COUNT(*) INTO n FROM apex_appl_search_configs WHERE application_id=100 AND label='Vector-Search' AND search_type_code='VECTOR' AND query_type_code='TABLE' AND table_name='KNOWLEDGE_SEARCH' AND vector_provider_name='LOCAL_ONNX_EMBEDDINGS' AND pk1_column_name='CHUNK_ID' AND title_column_name='DOCUMENT_TITLE' AND description_column_name='CHUNK_DATA' AND return_max_results=10",1,'vector search configuration'),
      ("SELECT COUNT(*) INTO n FROM apex_application_page_regions WHERE application_id=100 AND ((page_id=2 AND region_static_id='knowledge-sources') OR (page_id=3 AND region_static_id='insert-knowledge-document' AND source_type_code='NATIVE_FORM') OR (page_id=6 AND region_static_id='search-results' AND source_type_code='NATIVE_SEARCH_REGION') OR (page_id=7 AND region_static_id='rag-chat'))",4,'report, form, native search and RAG regions'),
      ("SELECT COUNT(*) INTO n FROM apex_application_page_items WHERE application_id=100 AND page_id=3 AND item_name IN ('P3_ID','P3_DOCUMENT_TITLE','P3_DOCUMENT_HASH','P3_FILENAME','P3_MIME_TYPE','P3_UPDATED_AT','P3_DATA')",7,'document form fields'),
      ("SELECT COUNT(*) INTO n FROM apex_applications WHERE application_id=100 AND ai_server_name='Local Granite Playground'",1,'application AI service'),
      ("SELECT COUNT(*) INTO n FROM apex_application_page_items WHERE application_id=100 AND page_id=8 AND ((item_name='P8_QUESTION' AND display_as_code='NATIVE_TEXTAREA') OR (item_name IN ('P8_ANSWER','P8_SOURCES') AND display_as_code='NATIVE_DISPLAY_ONLY'))",3,'ORDS RAG page items'),
      ("SELECT COUNT(*) INTO n FROM apex_application_page_proc WHERE application_id=100 AND page_id=8 AND process_name='Generate ORDS RAG Answer' AND process_type_code='PLSQL' AND INSTR(UPPER(process_source),'APEX_WEB_SERVICE.MAKE_REST_REQUEST')>0 AND INSTR(UPPER(process_source),'ORDS_RAG')>0 AND INSTR(UPPER(process_source),'APEX_AI.GENERATE')>0",1,'ORDS RAG generation process'),
      (f"SELECT COUNT(*) INTO n FROM apex_appl_ai_agents a JOIN apex_workspace_ai_services s ON s.remote_server_id=a.remote_server_id WHERE a.application_id=100 AND a.agent_static_id='rag-example' AND s.remote_server_static_id='LOCAL_GRANITE' AND s.base_url='http://llama:8080/v1' AND s.provider_type_code='GENERIC_OPENAI' AND s.provider_api_code='RESPONSES' AND s.model_name='{MODEL}' AND s.is_default_for_new_apps='No'",1,'RAG agent and service'),
      ("SELECT COUNT(*) INTO n FROM apex_appl_ai_agent_tools WHERE application_id=100 AND agent_name='RAG example' AND tool_static_id='retrieval' AND tool_type_code='NATIVE_RETRIEVE_DATA' AND execution_point_code='ON_DEMAND'",1,'RAG retrieval tool'),
      ("SELECT COUNT(*) INTO n FROM apex_appl_page_comp_da_acts WHERE application_id=100 AND page_id=2 AND action_code='NATIVE_EXECUTE_PLSQL_CODE' AND INSTR(UPPER(JSON_VALUE(attributes,'$.plsql_code')), 'DOCUMENTATION_CHUNKER.REBUILD_ALL')>0 AND INSTR(UPPER(JSON_VALUE(attributes,'$.plsql_code')), 'ALL_MINILM_L12_V2')>0",1,'document chunk action'),
      ("SELECT COUNT(*) INTO n FROM apex_appl_page_comp_da_acts WHERE application_id=100 AND page_id=7 AND action_code='NATIVE_OPEN_AI_ASSISTANT' AND ai_agent_name='RAG example' AND JSON_VALUE(attributes,'$.display_as')='INLINE' AND JSON_VALUE(attributes,'$.container_selector')='.rag-chat-container'",1,'inline agent action'),
      ("SELECT COUNT(*) INTO n FROM user_objects WHERE object_name IN ('DOCUMENTATION_TAB','DOC_CHUNKS','KNOWLEDGE_SEARCH','DOCUMENTATION_CHUNKER') AND object_type IN ('TABLE','VIEW','PACKAGE') AND status='VALID'",4,'supporting objects'),
      ("SELECT COUNT(*) INTO n FROM user_mining_models WHERE model_name='ALL_MINILM_L12_V2'",1,'embedding model'),
    ]
    assertions='\n'.join(f"{query}; expect(n,{count},'{label}');" for query,count,label in checks)
    return f"""
DECLARE
 n NUMBER;
 PROCEDURE expect(value NUMBER, wanted NUMBER, label VARCHAR2) IS
 BEGIN
  DBMS_OUTPUT.PUT_LINE(CASE WHEN value=wanted THEN 'PASS' ELSE 'FAIL' END||' | '||label||' | observed='||value||' expected='||wanted);
  IF value<>wanted THEN RAISE_APPLICATION_ERROR(-20040,'Application contract mismatch: '||label); END IF;
 END;
BEGIN
 {assertions}
 DBMS_OUTPUT.PUT_LINE('APPLICATION_METADATA_PARTIAL_VERIFIED');
END;
/
"""


class Form(HTMLParser):
    def __init__(self, text):
        super().__init__()
        self.inputs = {}
        self.ids = {}
        self.feed(text)

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag in ('input','textarea','button'):
            if 'name' in attrs:
                self.inputs[attrs['name']] = attrs.get('value','')
            if 'id' in attrs:
                self.ids[attrs['id']] = attrs.get('value','')


def verify_search_response(data, expected_title=None):
    configs = data.get('configs',[])
    rows = [row.get('row','') for config in configs for row in config.get('results',[])]
    if data.get('error') or len(configs)!=1 or not 1<=len(rows)<=10:
        raise ValueError('Native Page 6 search must return one configuration and one to ten results')
    if expected_title and not any(expected_title in row for row in rows):
        raise ValueError('Native Page 6 search did not return its own fixture')
    for row in rows:
        if not row or not all(value in row for value in ('a-ResultsItem-title','a-ResultsItem-description')) or '&TITLE.' in row or '{if ' in row:
            raise ValueError('Native Page 6 result HTML is empty, incomplete or unexpanded')


def native_search(runtime, opener=None, search_term="oracle", expected_title=None):
    env = read_env()
    port = env['HOST_PORT']
    if not port.isdigit():
        raise ValueError('Invalid project ORDS port')
    base = f'http://127.0.0.1:{port}/ords/'
    # These checks target the local Compose-published ORDS port. Do not route
    # loopback traffic through a host-configured HTTP proxy.
    opener = opener or build_opener(ProxyHandler({}), HTTPCookieProcessor(CookieJar()))
    session = None
    phase = 'initial page load'

    def get(path):
        url = urljoin(base,path)
        if urlsplit(url).netloc != urlsplit(base).netloc:
            raise ValueError('Unexpected external APEX redirect')
        return opener.open(url,timeout=30).read().decode()

    def post(path, data):
        request = Request(base + path, data=urlencode(data).encode(), headers={
            'X-Requested-With':'XMLHttpRequest','Accept':'application/json'})
        try:
            return json.loads(opener.open(request,timeout=30).read())
        except (ValueError, OSError):
            raise ValueError('APEX HTTP check failed or returned a non-JSON response') from None

    try:
        friendly = 'r/gendev/apex-gendev-ecosystem/vector-search'
        phase = 'login page load'
        form = Form(get(friendly))
        if 'P9999_USERNAME' not in form.ids:
            raise ValueError('Expected the native APEX login page')
        payload = {'salt':form.ids.get('pSalt',''),'pageItems':{
            'itemsToSubmit':[{'n':'P9999_USERNAME','v':env.get('APP_USER','GENDEV')},
                             {'n':'P9999_PASSWORD','v':env['APP_USER_PASSWORD']},
                             {'n':'P9999_REMEMBER','v':'N'}],
            'protected':form.ids.get('pPageItemsProtected',''),
            'rowVersion':form.ids.get('pPageItemsRowVersion',''),'formRegionChecksums':[]}}
        data = {key:value for key,value in form.inputs.items() if not key.startswith('P9999_')}
        data.update(p_request='LOGIN',p_json=json.dumps(payload))
        phase = 'native login submission'
        result = post('wwv_flow.accept?'+urlencode({'p_context':form.ids.get('pContext','')}),data)
        if result.get('error') or not result.get('redirectURL'):
            raise ValueError('Native APEX test login failed')
        phase = 'post-login redirect'
        form = Form(get(result['redirectURL']))
        session = form.inputs.get('p_instance')
        phase = 'authenticated Page 6 render'
        text = get(friendly+'?'+urlencode({'session':session,'debug':'NO'}))
        form = Form(text)
        if 'P6_SEARCH' not in form.ids:
            raise ValueError('Authenticated Page 6 does not contain P6_SEARCH')
        options = re.search(r'\{[^{}]*externalPageItem[^{}]*\}',text)
        if not options:
            raise ValueError('Native Search widget initializer was not rendered')
        ajax = re.search(r'"?ajaxIdentifier"?\s*:\s*"((?:\\.|[^"\\])*)"',options.group())
        if not ajax:
            raise ValueError('Native Search AJAX identifier was not rendered')
        identifier = json.loads('"'+ajax.group(1)+'"')
        phase = 'native Page 6 search request'
        response = post('wwv_flow.ajax?'+urlencode({'p_context':form.ids.get('pContext','')}),{
            'p_flow_id':'100','p_flow_step_id':'6','p_instance':form.inputs.get('p_instance',''),
            'p_request':'PLUGIN='+identifier,'p_debug':'',
            'x02':json.dumps({'action':'SEARCH','query':search_term,'firstRow':1,'maxRows':10}),
            'p_json':json.dumps({'salt':form.ids.get('pSalt','')})})
        verify_search_response(response, expected_title)
        runtime.event('NATIVE_PAGE6_SEARCH_VERIFIED | configurations=1 and rendered results')
        rag_friendly = 'r/gendev/apex-gendev-ecosystem/rag-search'
        phase = 'authenticated Page 7 render'
        rag_text = get(rag_friendly+'?'+urlencode({'session':session,'debug':'NO'}))
        if 'Start chatting' not in rag_text or 'rag-chat-container' not in rag_text:
            raise ValueError('Authenticated Page 7 does not render the RAG start button and chat container')
        runtime.event('NATIVE_PAGE7_RENDER_VERIFIED | start button and chat container rendered')
    except (ValueError, RuntimeError):
        raise
    except Exception as exc:
        # Do not include URLs, cookies, credentials, session IDs, or request data.
        details = f'HTTP {exc.code}' if hasattr(exc, 'code') and isinstance(exc.code, int) else type(exc).__name__
        raise RuntimeError(f'Native APEX HTTP check failed during {phase} ({details})') from None
    finally:
        if session and session.isdigit():
            try:
                runtime.sql("BEGIN APEX_UTIL.SET_SECURITY_GROUP_ID(APEX_UTIL.FIND_SECURITY_GROUP_ID('GENDEV')); "
                            f"APEX_SESSION.DELETE_SESSION(p_session_id=>{session}); END;\n/\nCOMMIT;")
            except Exception:
                runtime.event('HTTP test session cleanup failed; no user sessions were selected for deletion')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source-only',action='store_true')
    parser.add_argument('--log')
    args = parser.parse_args()
    runtime = Runtime(args.log)
    try:
        verify_source()
        runtime.event('APPLICATION_SOURCE_CONTRACT_VERIFIED')
        if not args.source_only:
            output = runtime.sql(metadata_sql(),'APPLICATION_METADATA_PARTIAL_VERIFIED')
            for line in output.splitlines():
                if line.startswith(('PASS |','APPLICATION_METADATA_PARTIAL_VERIFIED')):
                    runtime.event(line)
            from apex_functional_probe import verify_pipeline, verify_agent, search_fixture
            verify_pipeline(runtime)
            verify_agent(runtime)
            with search_fixture(runtime) as fixture:
                native_search(runtime, search_term=fixture, expected_title=fixture)
            raise RuntimeError('Application verification incomplete: native Page 3 PDF upload and Page 7 assistant interaction remain unverified')
    except Exception as exc:
        # HTTP exceptions can include credential-bearing URLs; never print them.
        print(str(exc) if isinstance(exc,(ValueError,RuntimeError)) else 'Application verification failed',file=sys.stderr)
        sys.exit(1)
