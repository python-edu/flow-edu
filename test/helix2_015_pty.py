"""Navigation, references and system clipboard regressions (Linux PTY)."""
import base64
import re
import shutil
from science_005_pty import Sandbox
from helix2_009_render import Frame
from helix2_010_pty import screen
from helix2_012_pty import CONFIG, keys, save


def location(f):
    m = re.search(r'Ln\s+(\d+),\s+Col\s+(\d+)', screen(f).splitlines()[-1])
    assert m, screen(f)
    return tuple(map(int, m.groups()))


def start(s, text):
    s.toml.write_text(CONFIG)
    s.path.write_text(text)
    f = Frame(); f.feed(s.start())
    return f


def navigation():
    with Sandbox() as s:
        f = start(s, 'alpha beta\nsecond\nthird\n')
        keys(s, [b'g', b'w'], f)
        assert 'jump' in screen(f).splitlines()[-1], screen(f)
        keys(s, [b'a', b'a'], f)
        assert location(f) == (1, 7), location(f)
        keys(s, [b'2', b'j', b'i', b'!', b'\x1b', b'g', b'g', b'g', b'.'], f)
        assert location(f) == (3, 1), location(f)
        save(s)
        assert s.path.read_text() == 'alpha beta\nsecond\n!third\n'
    print('g w, g .: PASS', flush=True)
    for key in (b't', b'c', b'b'):
        with Sandbox() as s:
            f = start(s, ''.join(f'row{i:03}\n' for i in range(1, 81)))
            rows = [int(x) for x in re.findall(r'row(\d{3})', screen(f))]
            assert len(rows) > 10, rows
            expected = {b't': rows[0], b'c': rows[(len(rows)-1)//2], b'b': rows[-1]}[key]
            keys(s, [b'g', key], f)
            assert location(f) == (expected, 1), (key, expected, location(f))
    print('g t/c/b, actual viewport: PASS', flush=True)


def clipboard(key, expected, move=False):
    with Sandbox() as s:
        f = start(s, 'alpha beta\nsecond\n')
        keys(s, [b'w', b' '], f)
        output = s.send(key, .12); f.feed(output)
        assert b'\x1b]52;c;?' in output, output
        if move:
            keys(s, [b'j'], f)
        f.feed(s.send(b'\x1b]52;c;'+base64.b64encode(b'ZZ')+b'\x07', .55))
        save(s)
        assert s.path.read_text() == expected, s.path.read_text()
    print(f'System clipboard {key!r}, move={move}: PASS', flush=True)


def references():
    with Sandbox() as s:
        s.toml.write_text(CONFIG)
        s.path = s.root/'sample.py'; s.path.write_text('def example():\n    return 1\n\nexample()\nexample()\n')
        ty = shutil.which('ty'); assert ty
        (s.root/'bin'/'ty').symlink_to(ty)
        f = Frame(); f.feed(s.start()); f.feed(s.drain(2))
        keys(s,[b'4',b'l',b'g',b'r'],f); f.feed(s.drain(2))
        assert 'References' in screen(f) and 'sample.py:4' in screen(f), screen(f)
        keys(s,[b' ',b'l'],f)
        keys(s,[b'\x1b'],f)
        assert 'References' not in screen(f), screen(f)
    print('Actual ty references, focus and Escape: PASS', flush=True)

if __name__ == '__main__':
    navigation()
    clipboard(b'p', 'alpha ZZbeta\nsecond\n')
    clipboard(b'P', 'ZZalpha beta\nsecond\n')
    clipboard(b'p', 'alpha beta\nsecond\n', move=True)
    references()
