"""Check selected search ranges and automatic CSV layout after changing delimiter."""
from concurrent.futures import ThreadPoolExecutor
from helix2_012_pty import CONFIG, keys, edit, run
from science_005_pty import Sandbox
from helix2_009_render import Frame
from helix2_009_completion import save


def scoped_search():
    text = b'a;b\nc;d\ne;f\ng;h\ni;j\nk;l\nm;n\n'
    expected = text.replace(b';', b'@', 5)
    for suffix in ('txt', 'csv', 'py'):
        find = [b'5', b'x', b'/', b';', b'\r']
        edit(text, find + [b's', b'r', b'@'], expected, suffix)
        edit(text, find + [b'n', b'N', b's', b'c', b'XY', b'\x1b'], text.replace(b';', b'XY', 5), suffix)
        edit(text, [b'%', b'/', b';', b'\r', b's', b'r', b'@'], text.replace(b';', b'@'), suffix)
    # Scope includes only complete matches, not a match straddling its end.
    edit(b'aa ab aa\n', [b'w', b'/', b'a', b'\r', b's', b'r', b'Z'], b'ZZ ab aa\n')
    edit(b'alpha\nalpha\n', [b'x', b'/', b'nope', b'\r', b's'], b'alpha\nalpha\n')
    edit(b'a;b\nc;d\n', [b'x', b'/', b';', b'\x1b', b'd'], b'c;d\n')
    # Unicode before a match and an empty field.
    text = 'Kraków;;1\nGdańsk;;2\nPoznań;;3\n'.encode()
    edit(text, [b'2', b'x', b'/', b';', b'\r', b's', b'r', b'@'], text.replace(b';', b'@', 4), 'csv')


def separator_change():
    text = b'id;city;value\n1;A;7\n123;Long;123\n6;"A;B";\n9;;2\n'
    for sep in (b'@', b','):
        with Sandbox() as s:
            s.toml.write_text(CONFIG)
            s.path = s.root/'sample.csv'; s.path.write_bytes(text)
            f = Frame(); f.feed(s.start())
            y, x = f.find('id')
            def positions(ch):
                return [[j for j in range(x, f.cols) if f.cells.get((i, j), (' ', None))[0] == ch] for i in range(y, y+5)]
            before = positions(';')
            assert all(p[0] == before[0][0] and p[-1] == before[0][-1] for p in before), before
            keys(s, [b'/', b';', b'\r', b's', b'r', sep], f)
            f.feed(s.drain(.7))
            after = positions(sep.decode())
            assert all(p[0] == after[0][0] and p[-1] == after[0][-1] for p in after), after
            assert after == before, (before, after)
            save(s)
            assert s.path.read_bytes() == text.replace(b';', sep)
            # Undo should restore both actual contents and original delimiter layout.
            f.feed(s.send(b'u', .7))
            assert positions(';') == before, positions(';')
            save(s)
            assert s.path.read_bytes() == text


if __name__ == '__main__':
    with ThreadPoolExecutor(max_workers=2) as pool:
        results = list(pool.map(run, [scoped_search, separator_change]))
    raise SystemExit(any(results))
