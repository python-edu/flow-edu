"""Acceptance tests for prefix-only completion and Python indentation.

Run against a compiled candidate with the same argument as helix2_009_pty.py.
Uses an isolated environment, with an optional real ty from PATH.
"""
import os
import shutil
from science_005_pty import Sandbox
from helix2_009_render import Frame


def type_text(s, frame, text):
    for char in text:
        frame.feed(s.send(char.encode(), .2))


def save(s):
    for key in (b'\x1b', b':', b'w', b'\r'):
        s.send(key, .5)


def buffer_prefix():
    with Sandbox() as s:
        s.toml.write_text('input_mode = "helix2"\nspellcheck_enable = false\n')
        s.path.write_bytes(b'Calculate\nrecalculate\n\n')
        f = Frame(); f.feed(s.start())
        s.send(b'j'); s.send(b'j'); s.send(b'i')
        type_text(s, f, 'ca')
        f.feed(s.drain(.7))
        # Inspect the screen, not just output text that might be from the file.
        screen = [''.join(f.cells.get((y,x), (' ',None))[0] for x in range(f.cols)) for y in range(f.rows)]
        assert sum('Calculate' in line for line in screen) >= 2, screen
        assert sum('recalculate' in line for line in screen) == 1, screen
        s.send(b'\r'); save(s)
        assert s.path.read_bytes() == b'Calculate\nrecalculate\nCalculate\n', s.path.read_bytes()
        print('case-independent strict prefix, original spelling: PASS', flush=True)


def python_indent():
    for action in (b'A\r', b'o'):
        with Sandbox() as s:
            s.path = s.root/'sample.py'; s.path.write_bytes(b'def calculate(values):\n')
            s.toml.write_text('input_mode = "helix2"\nspellcheck_enable = false\ncompletion_trigger = "manual"\n')
            s.start()
            for k in action:
                s.send(bytes([k]), .3)
            s.send(b'return values', .6); save(s)
            assert s.path.read_bytes() == b'def calculate(values):\n    return values\n', (action,s.path.read_bytes())
            print('Python indent '+repr(action)+': PASS', flush=True)


def member_prefix():
    ty = shutil.which('ty')
    if not ty:
        print('real ty not on PATH: SKIP', flush=True)
        return
    with Sandbox() as s:
        s.path = s.root/'sample.py'; s.path.write_bytes(b'import sys\n\n')
        s.toml.write_text('input_mode = "helix2"\nspellcheck_enable = false\n')
        os.symlink(ty, s.root/'bin'/'ty')
        f = Frame(); f.feed(s.start()); f.feed(s.send(b'j')); f.feed(s.send(b'i'))
        type_text(s, f, 'sys.p')
        f.feed(s.drain(3.0))
        rows = [''.join(f.cells.get((y,x), (' ',None))[0] for x in range(f.cols)) for y in range(f.rows)]
        assert any('path' in row for row in rows), rows
        assert any('platform' in row for row in rows), rows
        # Only the object members should appear in the visible suggestions.
        assert not any('setrecursionlimit' in row for row in rows), rows
        print('real ty member prefix sys.p: PASS', flush=True)



def compact_help():
    from science_004_pty import MOCK_LSP
    with Sandbox() as s:
        s.path = s.root/'sample.py'; s.path.write_bytes(b'\n')
        s.toml.write_text('input_mode = "helix2"\nspellcheck_enable = false\n')
        server = s.root/'bin'/'ty'
        server.write_text(MOCK_LSP.replace(
            "[{'label': 'calibrate', 'kind': 1}, {'label': 'ca_remote', 'kind': 1}]",
            "[{'label': 'calculate', 'kind': 3, 'detail': 'calculate(values, axis=0)', 'documentation': 'Full documentation unique sentence.'}]"))
        server.chmod(0o700)
        f = Frame(); f.feed(s.start()); f.feed(s.send(b'i'))
        type_text(s, f, 'ca'); f.feed(s.drain(2))
        def screen():
            return '\n'.join(''.join(f.cells.get((y,x), (' ',None))[0] for x in range(f.cols)) for y in range(f.rows))
        assert 'calculate' in screen() and 'function' in screen()
        assert 'calculate(values, axis=0)' in screen()
        assert 'Full documentation unique sentence.' not in screen()
        f.feed(s.send(b'\x1bOP', 1))  # F1
        assert 'Full documentation unique sentence.' in screen()
        print('symbol kind, short signature and F1 full docs: PASS',flush=True)


if __name__ == '__main__':
    buffer_prefix()
    python_indent()
    member_prefix()
    compact_help()
