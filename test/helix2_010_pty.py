"""Regressions from interactive Debian testing of Flow Science 0.0.9.
Run with the candidate executable path. The tests use isolated settings.
"""
from concurrent.futures import ThreadPoolExecutor
from science_005_pty import Sandbox
from helix2_009_render import Frame
from helix2_009_completion import save

CONFIG = 'input_mode = "helix2"\nspellcheck_enable = false\n'


def screen(f):
    return '\n'.join(''.join(f.cells.get((y,x), (' ',None))[0] for x in range(f.cols)) for y in range(f.rows))


def insert_before():
    for motion, expected in [(b'w', b'Zalpha beta\n'), (b'gl', b'Zalpha beta\n'), (b'fb', b'Zalpha beta\n')]:
        with Sandbox() as s:
            s.toml.write_text(CONFIG)
            s.path.write_bytes(b'alpha beta\n')
            s.start()
            for key in motion: s.send(bytes([key]), .25)
            s.send(b'i'); s.send(b'Z'); save(s)
            assert s.path.read_bytes() == expected, (motion, s.path.read_bytes())


def last_word():
    for spaces in (b'', b'  '):
        with Sandbox() as s:
            s.toml.write_text(CONFIG)
            s.path.write_bytes(b'alpha beta'+spaces+b'\n    gamma\n')
            f=Frame(); f.feed(s.start()); f.feed(s.send(b'w'))
            f.feed(s.send(b'w'))
            y,x=f.find('beta')
            assert f.visible and f.y==y, (f.y,y, f.x)
            assert f.background(y+1,x-6)!=(64,82,102)
            s.send(b'd'); save(s)
            assert s.path.read_bytes()==b'alpha \n    gamma\n', s.path.read_bytes()


def numeric_completion():
    import pexpect
    from science_005_pty import BINARY
    with Sandbox() as s:
        s.toml.write_text(CONFIG)
        s.path = s.root/'sample.py'; s.path.write_bytes(b'\n')
        data = s.root/'data.csv'; data.write_bytes(b'id;value\n1024;104\n')
        s.proc = pexpect.spawn(BINARY, ['-X','--no-stdin','--dark','-N','-s',str(s.path),str(data)],
                              cwd=s.tmp.name, env=s.env, dimensions=(40,140), encoding=None)
        f=Frame(); f.feed(s.drain(2)); f.feed(s.send(b'i'))
        for k in b'10': f.feed(s.send(bytes([k]), .45))
        f.feed(s.drain(.6))
        assert 'completion' in screen(f).splitlines()[-1], screen(f)
        # CSV contains both values, and the menu must display them again.
        assert screen(f).count('1024') >= 2 and screen(f).count('104') >= 2, screen(f)


def punctuation_enter():
    with Sandbox() as s:
        s.toml.write_text(CONFIG)
        s.path=s.root/'sample.py'; s.path.write_bytes(b'elsewhere = 1\nif True:\n    pass\n\n')
        f=Frame(); f.feed(s.start())
        for k in b'jjji': f.feed(s.send(bytes([k]), .25))
        for k in b'else:': f.feed(s.send(bytes([k]), .25))
        f.feed(s.send(b'\r', .5)); f.feed(s.send(b'pass', .5)); save(s)
        assert s.path.read_bytes()==b'elsewhere = 1\nif True:\n    pass\nelse:\n    pass\n', s.path.read_bytes()


def keypad():
    # Kitty extended protocol, keypad 3 and Num Lock modifier (128 + 1).
    with Sandbox() as s:
        s.toml.write_text(CONFIG)
        s.path.write_bytes(b'alpha\nbeta\ngamma\ndelta\n')
        s.start(); s.send(b'\x1b[57402;129u'); s.send(b'x'); s.send(b'd'); save(s)
        assert s.path.read_bytes()==b'delta\n', s.path.read_bytes()
    with Sandbox() as s:
        s.toml.write_text(CONFIG)
        s.path.write_bytes(b'alpha\nbeta\ngamma\n')
        s.start(); s.send(b'\x1b[106;129u'); s.send(b'x'); s.send(b'd'); save(s)
        assert s.path.read_bytes()==b'alpha\ngamma\n', s.path.read_bytes()


def palette_contiguous():
    with Sandbox() as s:
        s.toml.write_text(CONFIG); f=Frame(); f.feed(s.start()); f.feed(s.send(b':'))
        f.feed(s.send(b'y')); f.feed(s.send(b'a')); f.feed(s.drain(.7))
        assert 'Copy all' not in screen(f), screen(f)


def search_color():
    with Sandbox() as s:
        s.toml.write_text(CONFIG); s.path.write_bytes(b'value alpha\nvalue beta\n')
        f=Frame(); f.feed(s.start()); f.feed(s.send(b'/')); f.feed(s.send(b'value', .6))
        y,x=f.find('value alpha'); assert f.background(y,x)!=(197,212,234),f.background(y,x)
        assert 'Toggle case folded find mode' not in screen(f), screen(f)


def spell_strings():
    with Sandbox() as s:
        s.toml.write_text('input_mode = "helix2"\n'); s.path=s.root/'sample.py'
        s.path.write_text('print("friend frend please pleas")\n# enviromental\n')
        out=s.start()+s.drain(3)
        assert out.count('•'.encode()) >= 2, out.count('•'.encode())


def spell_csv_correction():
    with Sandbox() as s:
        s.toml.write_text('input_mode = "helix2"\n')
        s.path = s.root/'sample.csv'
        s.path.write_text('city;value;description\nKraków;104;enviromental\n')
        f=Frame(); f.feed(s.start()); f.feed(s.drain(3)); f.feed(s.send(b'j',1.2))
        assert 'Spelling: enviromental' in screen(f), screen(f)
        f.feed(s.send(b' ')); f.feed(s.send(b'z',2)); f.feed(s.drain(1))
        assert 'environmental' in screen(f), screen(f)
        s.send(b'\x1b[B',.4); s.send(b'\r',1); save(s)
        assert s.path.read_text()=='city;value;description\nKraków;104;environmental\n', s.path.read_text()


def diagnostic_line():
    from science_007_pty import install, setup
    with Sandbox() as s:
        setup(s); install(s, 'ty', 'ruff')
        f=Frame(); f.feed(s.start()); f.feed(s.drain(2)); f.feed(s.send(b'l',.8))
        assert 'PrimaryOnlyIssue' in screen(f), screen(f)
        f.feed(s.send(b'j',.8))
        assert 'SecondaryOnlyIssue' in screen(f), screen(f)
        f.feed(s.send(b'i',.7))
        assert 'SecondaryOnlyIssue' not in screen(f), screen(f)


if __name__=='__main__':
    def run(fn):
        try: fn(); print(fn.__name__+': PASS',flush=True); return 0
        except AssertionError as e: print(fn.__name__+': FAIL '+str(e)[:300],flush=True); return 1
    with ThreadPoolExecutor(max_workers=2) as pool:
        results=list(pool.map(run,[insert_before,last_word,numeric_completion,punctuation_enter,keypad,palette_contiguous,search_color,spell_strings,spell_csv_correction,diagnostic_line]))
    raise SystemExit(any(results))
