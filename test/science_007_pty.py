"""Linux terminal tests for primary/fallback/diagnostics-only LSP roles.
Run: python test/science_007_pty.py zig-out/bin/flow
Uses local mock processes, pexpect and isolated user state, no network.
"""
from science_005_pty import Sandbox, rendered_text
import json
from pathlib import Path
import concurrent.futures

MOCK = r'''#!/usr/bin/python3
import json, sys, os
from pathlib import Path
name = Path(sys.argv[0]).name
uri = None

def send(message):
    body = json.dumps(message).encode()
    sys.stdout.buffer.write(b'Content-Length: ' + str(len(body)).encode() + b'\r\n\r\n' + body)
    sys.stdout.buffer.flush()

def diagnostics(clear=False):
    row = 1 if name == 'ruff' else 0
    message = 'SecondaryOnlyIssue' if name == 'ruff' else 'PrimaryOnlyIssue'
    values = [] if clear else [{'range': {'start': {'line': row, 'character': 0}, 'end': {'line': row, 'character': 1}}, 'severity': 1, 'source': name, 'message': message}]
    send({'jsonrpc':'2.0','method':'textDocument/publishDiagnostics','params':{'uri':uri,'diagnostics':values}})

while True:
    headers = {}
    while True:
        line = sys.stdin.buffer.readline()
        if not line: sys.exit(0)
        if not line.strip(): break
        k,v=line.decode().split(':',1); headers[k.lower()]=v.strip()
    msg=json.loads(sys.stdin.buffer.read(int(headers['content-length'])))
    method=msg.get('method')
    with open(name+'.jsonl','a') as log: log.write(json.dumps(msg)+'\n')
    if method=='exit': sys.exit(0)
    if method=='textDocument/didOpen':
        uri=msg['params']['textDocument']['uri']; diagnostics()
    if method=='textDocument/didChange' and name=='ruff': diagnostics(clear=True)
    if 'id' not in msg or method is None: continue
    if method=='initialize':
        result={'capabilities':{'textDocumentSync':{'openClose':True,'change':1,'save':True},'completionProvider':{'triggerCharacters':['.'],'resolveProvider':False},'hoverProvider':True,'codeActionProvider':True}}
    elif method=='textDocument/completion':
        result=[{'label':'ca_remote','kind':1}]
    elif method=='textDocument/codeAction':
        row=msg['params']['range']['start']['line']
        result=[{'title':'Fix '+name,'kind':'quickfix','isPreferred':True,'edit':{'changes':{uri:[{'range':{'start':{'line':row,'character':0},'end':{'line':row,'character':1}},'newText':'z'}]}}}]
    elif method=='textDocument/hover': result={'contents':'mock hover'}
    else: result=None
    send({'jsonrpc':'2.0','id':msg['id'],'result':result})
'''


def install(s,*names):
    s.env['PATH']=str(s.root/'bin')+':/usr/bin:/bin'
    for name in names:
        p=s.root/'bin'/name; p.write_text(MOCK); p.chmod(0o700)


def messages(s,name):
    log=s.root/(name+'.jsonl')
    if not log.exists(): return []
    return [json.loads(l) for l in log.read_text().splitlines() if l]


def methods(s,name): return [m.get('method') for m in messages(s,name)]


def setup(s, config=''):
    s.path=s.root/'sample.py'; s.path.write_text('a = 1\nb = 2\n\n')
    s.toml.write_text('input_mode = "science"\nspellcheck_enable = false\n')
    if config:
        ft=s.settings/'file_type'; ft.mkdir(); (ft/'python.conf').write_text(config)


def panel(s):
    menu,out=s.palette('show diagnostics panel','science')
    return rendered_text(out+s.drain(.6))


def health():
    with Sandbox() as s:
        s.env['PATH']=str(s.root/'bin')
        assert 'Configured language server: ty (not found; optional)' in s.report('python')
        assert 'Diagnostics/action server: ruff (not found; optional)' in s.report('python')
        install(s,'jedi-language-server','ruff')
        report=s.report('python')
        assert 'Configured language server: jedi-language-server (available on PATH)' in report,report
        assert 'Diagnostics/action server: ruff (available on PATH)' in report
        assert not messages(s,'jedi-language-server') and not messages(s,'ruff')
        install(s,'ty')
        assert 'Configured language server: ty (available on PATH)' in s.report('python')


def dual():
    with Sandbox() as s:
        setup(s); install(s,'ty','ruff','jedi-language-server')
        s.start(); s.drain(2)
        assert 'textDocument/didOpen' in methods(s,'ty'),methods(s,'ty')
        assert 'textDocument/didOpen' in methods(s,'ruff'),methods(s,'ruff')
        assert not methods(s,'jedi-language-server')
        out=panel(s)
        assert b'PrimaryOnlyIssue' in out and b'SecondaryOnlyIssue' in out,out[-2500:]
        # Return to the editor, change text, and show diagnostics again.
        s.send(b'\x1b'); s.send(b'\x1b'); s.send(b'gg'); s.send(b'i'); s.send(b'x'); s.send(b'\x1b'); s.drain(1)
        assert 'textDocument/didChange' in methods(s,'ty'),methods(s,'ty')
        assert 'textDocument/didChange' in methods(s,'ruff'),methods(s,'ruff')
        out=panel(s)
        assert b'PrimaryOnlyIssue' in out and b'SecondaryOnlyIssue' not in out,out[-2500:]
        s.send(b'\x1b'); s.send(b'\x1b'); s.send(b':'); s.send(b'w'); s.send(b'\r',1)
        assert 'textDocument/didSave' in methods(s,'ty'),methods(s,'ty')
        assert 'textDocument/didSave' in methods(s,'ruff'),methods(s,'ruff')


def fallback():
    with Sandbox() as s:
        setup(s); install(s,'jedi-language-server','ruff'); s.start(); s.drain(2)
        assert 'textDocument/didOpen' in methods(s,'jedi-language-server')
        assert 'textDocument/didOpen' in methods(s,'ruff')
        assert not methods(s,'ty')
        s.send(b'j'); s.send(b'j'); s.send(b'i'); s.send(b'c'); s.send(b'a'); s.drain(1)
        assert 'textDocument/completion' in methods(s,'jedi-language-server'),methods(s,'jedi-language-server')
        assert 'textDocument/completion' not in methods(s,'ruff')


def secondary_alone():
    with Sandbox() as s:
        setup(s); install(s,'ruff'); out=s.start()+s.drain(2)
        assert s.proc.isalive()
        assert b'executablenotfound' not in rendered_text(out)
        assert 'textDocument/didOpen' in methods(s,'ruff')
        s.send(b'j'); s.send(b'j'); s.send(b'i'); s.send(b'c'); s.send(b'a'); s.drain(1)
        assert 'textDocument/didChange' in methods(s,'ruff')
        assert 'textDocument/completion' not in methods(s,'ruff')


def config_policy(policy):
    with Sandbox() as s:
        setup(s,'language_server ["custom-ls","--stdio"]\nlanguage_server_fallback []\ndiagnostic_server []\nlsp_completion "'+policy+'"\n')
        install(s,'custom-ls','ty','ruff')
        assert 'LSP completion: '+policy in s.report('python')
        s.start(); s.drain(2)
        assert 'textDocument/didOpen' in methods(s,'custom-ls')
        assert not methods(s,'ty') and not methods(s,'ruff')
        s.send(b'j'); s.send(b'j'); s.send(b'i'); s.send(b'c'); s.send(b'a'); s.drain(1)
        assert ('textDocument/completion' in methods(s,'custom-ls'))==(policy=='automatic'),methods(s,'custom-ls')
        if policy!='automatic':
            s.send(b'\x18'); s.drain(1)
            assert ('textDocument/completion' in methods(s,'custom-ls'))==(policy=='manual'),methods(s,'custom-ls')


def action_policy(policy, expected):
    with Sandbox() as s:
        setup(s,'lsp_code_actions "'+policy+'"\n'); install(s,'ty','ruff')
        s.start(); s.drain(2)
        if expected=='ruff': s.send(b'j')
        _,out=s.palette('apply preferred quick fix','science'); s.drain(1)
        for name in ['ty','ruff']:
            requests=[m for m in messages(s,name) if m.get('method')=='textDocument/codeAction']
            assert bool(requests)==(name==expected),(name,requests,out[-1000:])
            if requests:
                diags=requests[-1]['params']['context']['diagnostics']
                assert diags and all(d['source']==name for d in diags),diags
        assert s.path.read_text()=='a = 1\nb = 2\n\n','action saved without permission'
        s.send(b':'); s.send(b'w'); s.send(b'\r',1)
        text=s.path.read_text()
        assert text==({'ty':'z = 1\nb = 2\n\n','ruff':'a = 1\nz = 2\n\n',None:'a = 1\nb = 2\n\n'}[expected]),(text,out[-2000:])


def diagnostic_policy(policy):
    with Sandbox() as s:
        setup(s,'lsp_diagnostics "'+policy+'"\n'); install(s,'ty','ruff')
        assert 'LSP diagnostics display: '+policy in s.report('python')
        s.start(); s.drain(2); out=panel(s)
        assert (b'PrimaryOnlyIssue' in out)==(policy in ('all','primary')),out[-1000:]
        assert (b'SecondaryOnlyIssue' in out)==(policy in ('all','diagnostic')),out[-1000:]


if __name__=='__main__':
    tests=[('health and fallback selection',health),('two servers, separate diagnostics and save',dual),('fallback completion',fallback),('secondary without primary',secondary_alone)]+[(p+' completion policy',lambda p=p:config_policy(p)) for p in ['automatic','manual','disabled']]+[(p+' action routing',lambda p=p,e=e:action_policy(p,e)) for p,e in [('primary','ty'),('diagnostic','ruff'),('prefer_diagnostic','ruff'),('disabled',None)]]+[(p+' diagnostics display',lambda p=p:diagnostic_policy(p)) for p in ['primary','diagnostic','disabled']]
    def run(test):
        name,fn=test
        try: fn(); return name+': PASS',True
        except Exception as e: return name+': FAIL '+repr(e),False
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
        results=[]
        for future in concurrent.futures.as_completed([pool.submit(run,test) for test in tests]):
            text,ok=future.result(); results.append((text,ok)); print(text,flush=True)
    raise SystemExit(0 if all(ok for _,ok in results) else 1)
