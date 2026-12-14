"""Optional integration tests with real ty, Ruff and Jedi on PATH (Linux).
Run: python test/science_007_real.py zig-out/bin/flow
Uses a temporary project and configuration. Tools are not installed by this script.
"""
from science_005_pty import Sandbox, rendered_text
from pathlib import Path
import shutil
import os
import time


def tools(s, names):
    for name in names:
        path=shutil.which(name)
        assert path, f'{name} not on PATH'
        (s.root/'bin'/name).symlink_to(Path(path).resolve())
    s.env['PATH']=str(s.root/'bin')+':/usr/bin:/bin'
    s.path=s.root/'sample.py'
    s.toml.write_text('input_mode = "science"\nspellcheck_enable = false\n')


def log(s,name):
    return (s.root/'state/flow-science'/('lsp-'+name+'.log')).read_text()


def diagnostics_and_quickfix():
    with Sandbox() as s:
        tools(s,['ty','ruff','jedi-language-server'])
        s.path.write_text('import os\n\nx: int = "abc"\n')
        (s.root/'pyproject.toml').write_text('[tool.ruff.lint]\nselect = ["F"]\n')
        assert 'Configured language server: ty (available on PATH)' in s.report('python')
        s.start(); s.drain(5)
        _,out=s.palette('show diagnostics panel','science')
        out=rendered_text(out+s.drain(1))
        assert b'importedbutunused' in out and b'notassignableto' in out,out[-2500:]
        # Return to the document and select the diagnostic at the import name.
        s.send(b'\x1b'); s.send(b'\x1b'); s.send(b'gg'); s.send(b'g9')
        _,out=s.palette('apply preferred quick fix','science'); s.drain(2)
        assert 'textDocument/codeAction' in log(s,'ruff')
        assert 'textDocument/codeAction' not in log(s,'ty')
        assert s.path.read_text()=='import os\n\nx: int = "abc"\n','quick fix saved automatically'
        s.send(b':'); s.send(b'w'); s.send(b'\r',1)
        assert 'import os' not in s.path.read_text(),(s.path.read_text(),out[-2000:])
        assert 'x: int = "abc"' in s.path.read_text()


def fallback_and_completion():
    with Sandbox() as s:
        tools(s,['jedi-language-server','ruff'])
        s.path.write_text('import math\n\n')
        assert 'Configured language server: jedi-language-server (available on PATH)' in s.report('python')
        s.start(); s.drain(5)
        s.send(b'j'); s.send(b'i')
        for c in 'math.sq': s.send(c.encode(),.35)
        # Jedi's first analysis can finish after the cursor has moved.
        # Explicit completion after initialization verifies the fallback route.
        s.drain(8)
        s.send(b'\x18')
        out=s.drain(8)
        jl=log(s,'jedi-language-server')
        assert 'textDocument/completion' in jl and 'sqrt' in jl, jl[-4000:]
        assert 'textDocument/completion' not in log(s,'ruff')
        assert s.proc.isalive()

if __name__=='__main__':
    diagnostics_and_quickfix(); print('ty + Ruff diagnostics and quick fix: PASS',flush=True)
    fallback_and_completion(); print('Jedi fallback and completion: PASS',flush=True)
