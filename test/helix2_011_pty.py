"""Interactive regression cases from the 0.0.10 Debian trial.
Run: python test/helix2_011_pty.py /path/to/flow
Set PATH to include real ty and ruff to exercise the LSP tests.
"""
import re
import shutil
from concurrent.futures import ThreadPoolExecutor
from science_005_pty import Sandbox
from helix2_009_render import Frame
from helix2_009_completion import save
from helix2_010_pty import screen

CONFIG = 'input_mode = "helix2"\nspellcheck_enable = false\n'


def keys(s, seq, frame=None):
    for key in seq:
        out = s.send(key, .3)
        if frame is not None:
            frame.feed(out)


def replace_character():
    for contents, seq, expected in (
        (b'alpha beta\n', [b'r', b'Z'], b'Zlpha beta\n'),
        (b'alpha beta\n', [b'w', b'r', b'Z'], b'ZZZZZZbeta\n'),
        ('ąlpha beta\n'.encode(), [b'r', b'Z'], b'Zlpha beta\n'),
    ):
        with Sandbox() as s:
            s.toml.write_text(CONFIG)
            s.path.write_bytes(contents)
            s.start(); keys(s, seq); save(s)
            assert s.path.read_bytes() == expected, s.path.read_bytes()


def redo_shortcuts():
    for redo in (b'U',):
        with Sandbox() as s:
            s.toml.write_text(CONFIG)
            s.path.write_bytes(b'alpha beta\n')
            s.start(); keys(s, [b'i', b'Z', b'\x1b', b'u', redo]); save(s)
            assert s.path.read_bytes() == b'Zalpha beta\n', (redo, s.path.read_bytes())


def numbered_spelling():
    for keypad in (False, True):
        with Sandbox() as s:
            s.toml.write_text('input_mode = "helix2"\n')
            s.path = s.root/'sample.csv'
            s.path.write_text('city;value;description\nKraków;104;enviromental\n')
            f = Frame(); f.feed(s.start()); f.feed(s.drain(3))
            keys(s, [b'j', b' ', b'z'], f); f.feed(s.drain(2))
            m = re.search(r'([1-9])\. environmental\b(?!ly)', screen(f))
            assert m, screen(f)
            n = int(m.group(1))
            key = f'\x1b[{57399+n};129u'.encode() if keypad else str(n).encode()
            s.send(key, .7); save(s)
            assert s.path.read_text() == 'city;value;description\nKraków;104;environmental\n', s.path.read_text()


def real_tools(s):
    for n in ('ty', 'ruff'):
        p = shutil.which(n)
        if not p:
            return False
        (s.root/'bin'/n).symlink_to(p)
    s.toml.write_text(CONFIG)
    s.path = s.root/'sample.py'
    return True


def real_member():
    for module, name in [('sys','abiflags'), ('os','CLD_DUMPED')]:
        with Sandbox() as s:
            if not real_tools(s): return 'SKIP (ty/Ruff unavailable)'
            s.path.write_text(f'import {module}\n\n')
            f=Frame(); f.feed(s.start()); f.feed(s.drain(2))
            keys(s, [b'j', b'i'] + [c.encode() for c in module+'.'], f)
            f.feed(s.drain(3))
            assert 'completion' in screen(f).splitlines()[-1], screen(f)
            assert name in screen(f), screen(f)
            if module=='sys':
                f.feed(s.send(b'p', .5)); f.feed(s.drain(2))
                assert 'platform' in screen(f) and 'path' in screen(f), screen(f)
                assert 'abiflags' not in screen(f), screen(f)


def undefined_member():
    with Sandbox() as s:
        if not real_tools(s): return 'SKIP (ty/Ruff unavailable)'
        s.path.write_text('import os\n\n')
        f=Frame(); f.feed(s.start()); f.feed(s.drain(2))
        keys(s,[b'j',b'i',b's',b'y',b's',b'.'],f); f.feed(s.drain(2))
        f.feed(s.send(b'\x18',2))
        assert '__annotations__' not in screen(f) and '__class__' not in screen(f), screen(f)


def fstring():
    with Sandbox() as s:
        if not real_tools(s): return 'SKIP (ty/Ruff unavailable)'
        s.path.write_text('\n')
        f=Frame(); f.feed(s.start()); f.feed(s.drain(2))
        keys(s,[b'i']+[c.encode() for c in 'print(f""'],f); f.feed(s.drain(2))
        assert 'completion' not in screen(f).splitlines()[-1], screen(f)
        assert 'CommandNotFound: completion_cancel_if_empty' not in screen(f), screen(f)


def diagnostic_popup():
    with Sandbox() as s:
        if not real_tools(s): return 'SKIP (ty/Ruff unavailable)'
        s.path.write_text('import sys\nsys.exit()\nx = 1\ny = 2\nz = 3\n')
        f=Frame(); f.feed(s.start()); f.feed(s.drain(2))
        keys(s,[b'j',b'j'],f); f.feed(s.drain(1))
        assert 'Code is unreachable' in screen(f), screen(f)
        f.feed(s.send(b'\x1b',1.2))
        assert 'Code is unreachable' not in screen(f), screen(f)
        f.feed(s.send(b'j',1.2))
        assert 'Code is unreachable' not in screen(f), screen(f)
        f.feed(s.send(b'k',1.2))
        assert 'Code is unreachable' in screen(f), screen(f)


def tab_completion_and_indent():
    with Sandbox() as s:
        s.toml.write_text(CONFIG + 'completion_trigger = "manual"\n')
        s.path.write_bytes(b'Calculate\n\n')
        f=Frame(); f.feed(s.start())
        keys(s,[b'j',b'i',b'c',b'a',b'\t'],f)
        f.feed(s.drain(1))
        assert 'completion' in screen(f).splitlines()[-1], screen(f)
        assert screen(f).count('Calculate') >= 2, screen(f)
        keys(s,[b'\r'],f); save(s)
        assert s.path.read_bytes()==b'Calculate\nCalculate\n', s.path.read_bytes()
    with Sandbox() as s:
        s.toml.write_text(CONFIG + 'completion_trigger = "manual"\n')
        s.path=s.root/'sample.py'; s.path.write_text('def f():\n    \n')
        s.start(); keys(s,[b'j',b'A',b'\t',b'p',b'a',b's',b's']); save(s)
        assert s.path.read_text()=='def f():\n        pass\n', s.path.read_text()


def class_member():
    with Sandbox() as s:
        if not real_tools(s): return 'SKIP (ty/Ruff unavailable)'
        s.path.write_text('class Abc:\n    def __init__(self):\n        self.x = 1024\n\nax = Abc()\n\n')
        f=Frame(); f.feed(s.start()); f.feed(s.drain(2))
        keys(s,[b'5',b'j',b'i',b'a',b'x',b'.'],f); f.feed(s.drain(3))
        assert 'completion' in screen(f).splitlines()[-1], screen(f)
        assert '__annotations__' not in screen(f) and '__class__' not in screen(f), screen(f)
        assert re.search(r'│\s*⏵?\s*x\s+(?:field|variable|property)?\s*│',screen(f),re.M), screen(f)


def menu_near_bottom():
    with Sandbox() as s:
        s.toml.write_text(CONFIG+'completion_trigger = "manual"\n')
        words=[f'candidate_{i:02d}' for i in range(12)]
        s.path.write_text(' '.join(words)+'\n'+'\n'*34+'ca\n')
        f=Frame(); f.feed(s.start())
        keys(s,[b'3',b'5',b'j',b'A',b'\x18'],f); f.feed(s.drain(1))
        display=screen(f)
        assert 'completion' in display.splitlines()[-1],display
        menu_rows=[y for y,line in enumerate(display.splitlines()) if 'word' in line and 'candidate_' in line]
        assert len(menu_rows)>=7,display
        assert max(menu_rows)<f.rows-1,display


def blank_indentation():
    with Sandbox() as s:
        s.toml.write_text(CONFIG+'completion_trigger = "manual"\n')
        s.path=s.root/'sample.py'
        s.path.write_text('class Abc:\n    \n    def f(self):\n        pass    \n')
        f=Frame(); f.feed(s.start())
        y,x=f.find('class Abc:')
        assert all(f.cells.get((y+1,x+k),(' ',None))[0]==' ' for k in range(4)),screen(f)
        assert 'pass····' in screen(f),screen(f)


def command_palette_lower_left():
    with Sandbox() as s:
        s.toml.write_text(CONFIG)
        f=Frame(); f.feed(s.start())
        f.feed(s.send(b':', .7))
        long_y, long_x = f.find('Search commands')
        assert 6 <= long_y <= 24 and 35 <= long_x <= 45, (long_y, long_x, screen(f))
        f.feed(s.send(b'copy all', .8))
        short_y, short_x = f.find(': copy all')
        assert 26 <= short_y <= 32 and 35 <= short_x <= 45, (short_y, short_x, screen(f))
        result_y, result_x = f.find('Copy all')
        assert result_y == short_y + 1 and 35 <= result_x <= 45, screen(f)
        assert short_y > long_y, screen(f)
        f.feed(s.send(b'\x1b', .6))
        assert 'HX2' in screen(f).splitlines()[-1], screen(f)


def run(fn):
    try:
        result=fn(); print(fn.__name__+': '+(result or 'PASS'),flush=True); return 0
    except AssertionError as e:
        print(fn.__name__+': FAIL '+str(e)[:200],flush=True); return 1


if __name__=='__main__':
    with ThreadPoolExecutor(max_workers=3) as pool:
        results=list(pool.map(run,[replace_character,redo_shortcuts,numbered_spelling,real_member,undefined_member,fstring,diagnostic_popup,tab_completion_and_indent,class_member,menu_near_bottom,blank_indentation,command_palette_lower_left]))
    raise SystemExit(any(results))
