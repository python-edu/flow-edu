"""HX2 split cycling and language-aware indentation in the actual terminal build."""
import pexpect
from helix2_015_pty import Sandbox, Frame, screen, CONFIG, keys
from helix2_012_pty import edit
from helix2_009_completion import python_indent
from science_005_pty import BINARY


def split_cycle():
    for flag in ('--vsplit', '--hsplit'):
        with Sandbox() as s:
            s.toml.write_text(CONFIG)
            paths = [s.root / f'pane-{i}.txt' for i in range(3)]
            for i, path in enumerate(paths):
                path.write_text(f'Unique pane {i}\n')
            s.proc = pexpect.spawn(
                BINARY, ['-X', '--no-stdin', '--dark', '-N', flag, *map(str, paths)],
                cwd=s.tmp.name, env=s.env, dimensions=(40, 140), encoding=None,
            )
            f = Frame()
            f.feed(s.drain(2.5))

            def active(i):
                status = screen(f).splitlines()[-1]
                assert f'pane-{i}.txt' in status, (flag, i, status)

            active(0)
            for key, expected in ((b'z', 1), (b'z', 2), (b'z', 0),
                                  (b'u', 2), (b'u', 1), (b'u', 0)):
                keys(s, [b'g', key], f)
                active(expected)
            print(f'HX2 {flag}: gu/gz wrap in both directions: PASS', flush=True)
    with Sandbox() as s:
        s.toml.write_text(CONFIG)
        f = Frame()
        f.feed(s.start())
        keys(s, [b'g', b'u', b'g', b'z'], f)
        assert 'sample.txt' in screen(f).splitlines()[-1], screen(f)
    print('HX2 gu/gz with one pane: PASS', flush=True)


def toml_indent():
    start = b'documents = [\n]\n'
    expected = b'documents = [\n    "pathlib.md",\n]\n'
    edit(start, [b'o', b'"pathlib.md",'], expected, 'toml')
    edit(start, [b'A', b'\r', b'"pathlib.md",'], expected, 'toml')
    start = b'documents = [\n    "numpy.md",\n]\n'
    edit(start, [b'j', b'o', b'"pathlib.md",'],
         b'documents = [\n    "numpy.md",\n    "pathlib.md",\n]\n', 'toml')
    edit(start, [b'j', b'O', b'"pathlib.md",'],
         b'documents = [\n    "pathlib.md",\n    "numpy.md",\n]\n', 'toml')
    edit(b'title = "["\n', [b'o', b'value = 1'], b'title = "["\nvalue = 1\n', 'toml')
    print('TOML array, inherited indent, O and quoted bracket: PASS', flush=True)


if __name__ == '__main__':
    split_cycle()
    toml_indent()
    python_indent()
