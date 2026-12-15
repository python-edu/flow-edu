"""Flow Science 0.0.17: actual terminal, Git views, file opening, CSV."""
import os
import subprocess
import sys
from helix2_015_pty import Sandbox, start, screen, keys, save
from helix2_009_render import Frame
from helix2_012_pty import CONFIG


def terminal_venv():
    for active in (True, False):
        with Sandbox() as s:
            v = s.root / '.venv'
            s.env.pop('VIRTUAL_ENV', None)
            s.env['SHELL'] = '/bin/bash'
            if active:
                subprocess.run([sys.executable, '-m', 'venv', '--without-pip', str(v)], check=True)
                s.env['PATH'] = str(v/'bin') + ':' + s.env['PATH']
                s.env['VIRTUAL_ENV'] = str(v)
            f = start(s, 'alpha\n')
            keys(s, [b' ', b't'], f)
            f.feed(s.drain(.7))
            # Write observed interpreter and environment into an actual file.
            f.feed(s.send(b'python3 -c "import sys,os; open(\'terminal-result\',\'w\').write(str(sys.prefix != sys.base_prefix)+\'|\'+os.environ.get(\'VIRTUAL_ENV\',\'\')+\'|\'+sys.prefix)"\r', 1.5))
            result = (s.root/'terminal-result').read_text().split('|')
            assert result[0] == str(active), (result, screen(f))
            assert result[1] == (str(v) if active else ''), result
            if active: assert result[2] == str(v), result
            f.feed(s.send(b'exit\r', .8))
    print('Space t: real interpreter with and without inherited venv: PASS', flush=True)


def git_action(s, f, index):
    keys(s,[b" ", b"g"],f)
    f.feed(s.drain(.3))
    assert "Git status" in screen(f), screen(f)
    keys(s, [b"\x1b[B"] * index + [b"\r"], f)
    f.feed(s.drain(.4))


def git_views():
    with Sandbox() as s:
        f = start(s, 'alpha\n')
        git_action(s, f, 0)
        assert 'Not a Git repository' in screen(f), screen(f)
    with Sandbox() as s:
        def git(*args):
            return subprocess.check_output(['git', '-C',str(s.root),*args], env=s.env).decode()
        git('init','-q','-b','science'); git('config','user.name','Test'); git('config','user.email','test@example.invalid')
        s.path.write_text('alpha\n'); git('add','sample.txt'); git('commit','-qm','Initial fixture')
        s.path.write_text('alpha\nsecond\n'); git('add','sample.txt'); git('commit','-qm','Second fixture')
        s.path.write_text('alpha\nsecond\nchanged\n')
        s.toml.write_text(CONFIG)
        f=Frame(); f.feed(s.start())
        keys(s,[b' ',b'g'],f); f.feed(s.drain(.7))
        assert 'Git status' in screen(f) and 'Git diff' in screen(f) and 'Git push' not in screen(f), screen(f)
        keys(s,[b'\x1b'],f)
        before=git('rev-parse','HEAD'); index=(s.root/'.git/index').read_bytes(); status=git('--no-optional-locks','status','--porcelain')
        for k, expected in ((0,'M sample.txt'),(4,'science'),(3,'+changed'),(2,'Second fixture')):
            git_action(s, f, k)
            assert expected in screen(f), (k,screen(f))
            keys(s,[b'\x1b'],f)
        git_action(s, f, 1)
        assert 'Second fixture' in screen(f) and 'Initial fixture' in screen(f),screen(f)
        keys(s,[b'\r'],f); f.feed(s.drain(.4))
        assert '+second' in screen(f) and 'Second fixture' in screen(f), screen(f)
        keys(s,[b'\x1b'],f)
        assert before==git('rev-parse','HEAD') and status==git('--no-optional-locks','status','--porcelain') and index==(s.root/'.git/index').read_bytes()
    print('Git: no repo, status, branch, diff, full log, select commit, unchanged HEAD/index: PASS',flush=True)


def file_open():
    with Sandbox() as s:
        (s.root/'target.txt').write_text('opened real target\n')
        f=start(s,'plain words\ntarget.txt\n')
        keys(s,[b'g',b'f'],f); f.feed(s.drain(.7))
        assert 'Search files by name' in screen(f),screen(f)
        keys(s,[b'\x1b',b'j',b'g',b'f'],f); f.feed(s.drain(.7))
        assert 'opened real target' in screen(f), screen(f)
    print('gf: existing file and file picker fallback: PASS', flush=True)


def csv():
    text=b'id;city;value\n1;A;7\n123;Long;123\n6;"A;B";\n9;;2\n'
    for sep in (b'#',b'&'):
        with Sandbox() as s:
            s.toml.write_text(CONFIG); s.path=s.root/'sample.csv'; s.path.write_bytes(text)
            f=Frame();f.feed(s.start()); y,x=f.find('id')
            def positions(ch):
                return [[j for j in range(x,f.cols) if f.cells.get((i,j),(' ',None))[0]==ch] for i in range(y,y+5)]
            before=positions(';')
            keys(s,[b'/',b';',b'\r',b's',b'r',sep],f); f.feed(s.drain(.5))
            assert positions(sep.decode())==before,(before,positions(sep.decode()),screen(f))
            save(s); assert s.path.read_bytes()==text.replace(b';',sep)
            keys(s,[b'u'],f); assert positions(';')==before
    print('CSV: # and & visual alignment, exact bytes and undo: PASS',flush=True)

if __name__=='__main__':
    for test in (terminal_venv, git_views, file_open, csv): test()
