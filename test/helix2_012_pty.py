"""Flow Science 0.0.12: edit bytes and render cells in isolated PTYs."""
from concurrent.futures import ThreadPoolExecutor
import shutil
from science_005_pty import Sandbox
from science_004_pty import MOCK_LSP
from helix2_009_render import Frame
from helix2_009_completion import save
from helix2_010_pty import screen

CONFIG = 'input_mode = "helix2"\nspellcheck_enable = false\ncompletion_trigger = "manual"\n'


def keys(s, seq, frame=None):
    for key in seq:
        out = s.send(key, .30)
        if frame is not None:
            frame.feed(out)


def edit(text, seq, expected, suffix='txt'):
    with Sandbox() as s:
        s.toml.write_text(CONFIG)
        s.path = s.root / ('sample.' + suffix)
        s.path.write_bytes(text)
        s.start()
        keys(s, seq)
        save(s)
        assert s.path.read_bytes() == expected, (suffix, seq, s.path.read_bytes(), expected)


def search_replace():
    for suffix in ('txt', 'csv', 'py'):
        text = b'a;b;c\nd;e;f\n'
        find = [b'/', b';', b'\r']
        edit(text, find + [b's', b'r', b','], text.replace(b';', b','), suffix)
        edit(text, find + [b's', b'r', b',', b'u'], text, suffix)
        edit(text, find + [b's', b'c', b'XYZ', b'\x1b'], text.replace(b';', b'XYZ'), suffix)
        # Ordinary search still changes only one result.
        edit(text, find + [b'r', b','], text.replace(b';', b',', 1), suffix)
    text = 'Kraków;;b\n;;\n'.encode()
    edit(text, [b'/', b';', b'\r', b's', b'r', b','], text.replace(b';', b','), 'csv')
    edit(text, [b'/', b';', b'\r', b's', b'c', b'XX', b'\x1b'], text.replace(b';', b'XX'), 'csv')
    for suffix in ('txt', 'csv', 'py'):
        text = b'a;;;b;;c\n;;\n'
        find = [b'/', b';', b'\r', b's']
        # Individual keypresses, not only a single pasted string.
        edit(text, find + [b'c', b'X', b'Y', b'\x1b'], text.replace(b';', b'XY'), suffix)
        edit(text, find + [b'c', b'X', b'Y', b'\x1b', b'u'], text, suffix)
        edit(text, find + [b'c', b'\x1b'], text.replace(b';', b''), suffix)
    with Sandbox() as s:
        s.toml.write_text(CONFIG)
        f = Frame(); f.feed(s.start())
        keys(s, [b'%', b's'], f)
        assert 'CommandNotFound' not in screen(f), screen(f)
        assert 'Search with /' in screen(f), screen(f)
        save(s)
        assert s.path.read_text() == 'calculate\n\n'



def word_motion():
    for suffix in ('txt', 'csv', 'py'):
        for word in (b'w', b'W'):
            edit(b'first\n\n\n    second third\n', [word, word, b'd'],
                 b'first\n\n\n    third\n', suffix)
            # Count is a continuous span; empty lines never count as words.
            edit(b'first\n\n    second third\n', [b'2', word, b'd'], b'third\n', suffix)
        for word in (b'b', b'B'):
            edit(b'first\n\n    second\n', [b'2', b'j', word, b'd'], b'\n\n    second\n', suffix)
    edit(b'a;b;c\n', [b'W', b'd'], b'\n', 'csv')
    edit(b'a;b;c\n', [b'w', b'd'], b';b;c\n', 'csv')


def vertical_motion():
    for suffix in ('txt', 'csv', 'py'):
        text = b'first\nsecond\nthird\nfourth\n'
        edit(text, [b'3', b'l', b'2', b'j', b'i', b'!', b'\x1b'],
             b'first\nsecond\n!third\nfourth\n', suffix)
        edit(text, [b'3', b'j', b'3', b'l', b'2', b'k', b'i', b'!', b'\x1b'],
             b'first\n!second\nthird\nfourth\n', suffix)
    with Sandbox() as s:
        s.toml.write_text(CONFIG)
        s.path.write_bytes(b'alpha\nbeta\ngamma\n')
        f = Frame(); f.feed(s.start())
        y, x = f.find('alpha')
        keys(s, [b'2', b'x'], f)
        assert (f.y, f.x) == (y + 2, x), (f.y, f.x, y, x)
        assert f.background(y, x) == (64, 82, 102)
        assert f.background(y + 1, x) == (64, 82, 102)


def selection_color():
    for suffix in ('txt', 'csv', 'py'):
        with Sandbox() as s:
            s.toml.write_text(CONFIG)
            s.path = s.root / ('sample.' + suffix)
            s.path.write_text('a' * 105 + '\nsecond\n')
            f = Frame(); f.feed(s.start())
            y, x = f.find('a' * 100)
            f.feed(s.send(b'x', .6))
            for i in (0, 20, 79, 80, 95, 103):
                assert f.background(y, x + i) == (64, 82, 102), (suffix, i, f.background(y, x + i))


def cyclic_completion():
    text = b'ca_one ca_two ca_three\n\n'
    for motion, steps in ((b'\t', 3), (b'\x1b[Z', 3), (b'\t', 6)):
        with Sandbox() as s:
            s.toml.write_text(CONFIG); s.path.write_bytes(text)
            f = Frame(); f.feed(s.start())
            keys(s, [b'j', b'i', b'c', b'a', b'\t'], f); f.feed(s.drain(1))
            before = screen(f)
            before_cells = {pos: cell for pos, cell in f.cells.items() if pos[0] < f.rows - 1}
            assert 'completion' in before.splitlines()[-1], before
            keys(s, [motion], f)
            assert any(f.cells.get(pos) != cell for pos, cell in before_cells.items()), (motion, "did not move")
            keys(s, [motion] * (steps - 1), f)
            assert screen(f).splitlines()[:-1] == before.splitlines()[:-1], (motion, steps, before, screen(f))
            assert all(f.cells.get(pos) == cell for pos, cell in before_cells.items()), (motion, steps)
            keys(s, [b'\r'], f); save(s)
            assert s.path.read_bytes() in [text[:-1] + w + b'\n' for w in (b'ca_one', b'ca_two', b'ca_three')], s.path.read_bytes()


def callable_completion():
    for label, kind, expected in (('calculate', 3, 'calculate(Z)'), ('calculate', 2, 'calculate(Z)'), ('Calculate', 7, 'CalculateZ'), ('calculate', 6, 'calculateZ')):
        with Sandbox() as s:
            s.toml.write_text(CONFIG)
            s.path = s.root/'sample.py'; s.path.write_text('\n')
            server = s.root/'bin'/'ty'
            server.write_text(MOCK_LSP.replace("[{'label': 'calibrate', 'kind': 1}, {'label': 'ca_remote', 'kind': 1}]", repr([{'label': label, 'kind': kind}])))
            server.chmod(0o700)
            f = Frame(); f.feed(s.start()); f.feed(s.drain(1))
            keys(s, [b'i', b'c', b'a', b'\t'], f); f.feed(s.drain(3))
            assert 'completion' in screen(f).splitlines()[-1], screen(f)
            keys(s, [b'\r', b'Z'], f); save(s)
            assert s.path.read_text() == expected + '\n', (kind, s.path.read_text(), expected)


def real_function_completion():
    with Sandbox() as s:
        ty = shutil.which('ty')
        assert ty, "real ty is required for this test"
        (s.root/'bin'/'ty').symlink_to(ty)
        s.toml.write_text(CONFIG)
        s.path = s.root/'sample.py'; s.path.write_text('import sys\n\n')
        f = Frame(); f.feed(s.start()); f.feed(s.drain(2))
        keys(s, [b'j', b'i'] + [ch.encode() for ch in 'sys.getrecursionl'] + [b'\t'], f)
        f.feed(s.drain(3))
        assert 'getrecursionlimit' in screen(f) and 'completion' in screen(f).splitlines()[-1], screen(f)
        keys(s, [b'\r', b'Z'], f); save(s)
        assert s.path.read_text() == 'import sys\nsys.getrecursionlimit(Z)\n', s.path.read_text()


def run(fn):
    try:
        fn()
    except Exception as exc:
        print(fn.__name__ + ': FAIL ' + str(exc)[:2000], flush=True)
        return 1
    print(fn.__name__ + ': PASS', flush=True)
    return 0


if __name__ == '__main__':
    with ThreadPoolExecutor(max_workers=2) as pool:
        results = list(pool.map(run, [search_replace, word_motion, vertical_motion, selection_color, cyclic_completion, callable_completion, real_function_completion]))
    raise SystemExit(any(results))
