"""Flow Science 0.0.16, terminal regressions on actual binary."""
import base64
import os
import shutil
from helix2_015_pty import Sandbox, Frame, screen, CONFIG, keys, save, start, location


def diagnostics():
    with Sandbox() as s:
        s.path = s.root/'sample.py'
        s.toml.write_text(CONFIG)
        s.path.write_text('import os\nprint(unknown_value)\n\nprint(unknown_other)\n')
        for tool in ('ty', 'ruff'):
            path = shutil.which(tool)
            assert path, tool
            (s.root/'bin'/tool).symlink_to(path)
        f = Frame(); f.feed(s.start()); f.feed(s.drain(2))
        keys(s,[b' ', b'd'],f)
        f.feed(s.drain(.7))
        assert 'Diagnostics' in screen(f) and 'unknown_value' in screen(f), screen(f)
        keys(s,[b'\x1b[B',b'\x1b[B',b'\r'],f)
        f.feed(s.drain(.5))
        # The second row of the diagnostic panel belongs to an actual source location.
        assert 'Ln 2,' in screen(f) or 'Ln 4,' in screen(f), screen(f)
        keys(s,[b'\x1b'],f)
        assert 'Diagnostics' not in screen(f), screen(f)
    with Sandbox() as s:
        f = start(s, 'alpha\nbeta\n')
        keys(s,[b' ',b'd'],f)
        assert 'No diagnostics' in screen(f), screen(f)
    print('Diagnostics: focus, select location, close, empty: PASS',flush=True)


def clipboard_local():
    text = 'Kraków\n    druga linia\ntrzecia'
    for key in (b'p', b'P'):
        with Sandbox() as s:
            s.env.pop('WAYLAND_DISPLAY',None)
            s.env['DISPLAY'] = ':99'
            helper = s.root/'bin'/'xclip'
            # This tests the process adapter, not X11 itself.
            helper.write_text('#!/bin/sh\nprintf "%s" '+repr(text).replace('\\n','\n')+'\n')
            helper.chmod(0o700)
            f = start(s,'alpha beta\nsecond\n')
            keys(s,[b'w',b' ',key],f)
            save(s)
            expected = ('alpha '+text+'beta\nsecond\n') if key==b'p' else (text+'alpha beta\nsecond\n')
            assert s.path.read_text()==expected, (key,s.path.read_text(),expected)
    with Sandbox() as s:
        s.env.pop('DISPLAY',None); s.env.pop('WAYLAND_DISPLAY',None)
        f=start(s,'alpha beta\nsecond\n')
        keys(s,[b'w',b' '],f)
        output=s.send(b'p',.12); f.feed(output)
        assert b'\x1b]52;c;?' in output
        f.feed(s.send(b'\x1b]52;c;'+base64.b64encode(text.encode())+b'\x07',.7))
        save(s)
        assert s.path.read_text()=='alpha '+text+'beta\nsecond\n', s.path.read_text()
    print('Multiline clipboard: local adapter (simulated), OSC52 (simulated): PASS',flush=True)


def bracketed_paste():
    with Sandbox() as s:
        f=start(s,'alpha\n')
        keys(s,[b'i'],f)
        f.feed(s.send(b'\x1b[200~line one\n    line two\nline three\n\x1b[201~',.7))
        keys(s,[b'\x1b'],f); save(s)
        assert s.path.read_text()=='line one\n    line two\nline three\nalpha\n',repr(s.path.read_text())
    print('Bracketed paste: multiline and indentation: PASS',flush=True)


def files():
    with Sandbox() as s:
        (s.root/'deep').mkdir()
        for name in ['unit.log','u_n_i.txt','Żółć uni.txt','a space.txt']:
            (s.root/'deep'/name).write_text('unique target here\n')
        f=start(s,'alpha\n')
        keys(s,[b' ',b'f'],f); f.feed(s.drain(1))
        f.feed(s.send(b'uni',1))
        # 0.0.20 intentionally permits fuzzy fallback in the file picker only.
        assert 'unit.log' in screen(f) and 'u_n_i.txt' in screen(f),screen(f)
        assert f.find('unit.log')[0] < f.find('u_n_i.txt')[0],screen(f)
        assert 'Żółć uni.txt' in screen(f),screen(f)
        # The preview title is above the actual list; inspect the selected list row.
        y = next(i for i,row in enumerate(screen(f).splitlines()) if '⏵' in row and 'deep/unit.log' in row)
        x = screen(f).splitlines()[y].index('deep/unit.log')
        assert f.background(y,x)==(40,45,53) or f.background(y,x)==(64,82,102),f.background(y,x)
        keys(s,[b'\x1b'],f)
        keys(s,[b' ',b'e'],f); f.feed(s.drain(1))
        assert 'deep/' in screen(f),screen(f)
        assert '▸' in screen(f) or '▾' in screen(f),screen(f)
        keys(s,[b'\x1b'],f)
    print('File name substring filter, Unicode, tree folder labels: PASS',flush=True)


def keyhints():
    with Sandbox() as s:
        f=start(s,'alpha beta\nsecond\n')
        keys(s,[b' '],f); f.feed(s.drain(.7))
        y,x=f.find('Open file (current directory)')
        # The pointer must not cause the help overlay to jump to the opposite side.
        f.feed(s.send(f'\x1b[<35;{x+1};{y+1}M'.encode(),.5))
        assert f.find('Open file (current directory)')==(y,x), (y,x,f.find('Open file (current directory)'))
        assert 'Open last used palette' not in screen(f),screen(f)
    print('Stable help overlay and duplicate removal: PASS',flush=True)

def project_search():
    with Sandbox() as s:
        (s.root/'deep').mkdir()
        (s.root/'deep'/'other.txt').write_text('first line\n-unique target\n')
        f=start(s,'alpha\n')
        keys(s,[b' ',b'/'],f)
        f.feed(s.send(b'-unique',1.8))
        assert 'Find:' in screen(f) and 'other.txt:2' in screen(f) and '-unique target' in screen(f),screen(f)
        keys(s,[b'\r'],f); f.feed(s.drain(.7))
        assert 'Ln 2,' in screen(f) and 'other.txt' in screen(f),screen(f)
        keys(s,[b'\x1b'],f)
        assert 'other.txt:2' not in screen(f),screen(f)
    with Sandbox() as s:
        s.env['PATH']=str(s.root/'bin')
        f=start(s,'alpha\n')
        keys(s,[b' ',b'/'],f)
        assert 'requires ripgrep' in screen(f),screen(f)
    with Sandbox() as s:
        (s.root/'deep').mkdir()
        (s.root/'deep'/'other.txt').write_text('first\nToken123\ntoken456\n')
        f=start(s,'alpha\n'); keys(s,[b' ',b'/'],f)
        f.feed(s.send(b'Token[0-9]+',1.5))
        assert 'other.txt:2' not in screen(f), screen(f)
        f.feed(s.send(b'\x1br',1.5))
        assert '[regex]' in screen(f) and 'other.txt:2' in screen(f),screen(f)
        f.feed(s.send(b'\x1bc',1.5))
        assert '[regex, C]' in screen(f) and 'other.txt:3' not in screen(f),screen(f)
        f.feed(s.send(b'\x1bc',1.5))
        assert '[regex, i]' in screen(f) and 'other.txt:3' in screen(f),screen(f)
        for _ in range(3):
            f.feed(s.send(b'\x1bh',1.5))
            assert '[regex, i]' in screen(f),screen(f)
    print('Project search: literal, regex/case modes, recursive navigation, missing rg: PASS',flush=True)


def system_copy():
    with Sandbox() as s:
        f=start(s,'alpha\n    beta\ngamma\n')
        keys(s,[b'2',b'x',b' '],f)
        output=s.send(b'y',.5)
        import re
        m=re.search(rb'\x1b\]52;c;([A-Za-z0-9+/=]+)',output)
        assert m,output
        assert base64.b64decode(m[1])==b'alpha\n    beta\n',base64.b64decode(m[1])
    print('System copy: exact multi-line OSC52 payload: PASS',flush=True)


if __name__ == '__main__':
    diagnostics()
    clipboard_local()
    bracketed_paste()
    files()
    keyhints()
    project_search()
    system_copy()
