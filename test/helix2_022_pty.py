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


def global_search():
    match_bg = (64, 82, 102)
    for flag in ('--vsplit', '--hsplit', None):
        with Sandbox() as s:
            s.toml.write_text(CONFIG)
            paths = [s.root / 'first.txt', s.root / 'second.txt']
            paths[0].write_text('left needle end\nleft needle again\n')
            paths[1].write_text('right needle end\nright needle again\n')
            args = ['-X', '--no-stdin', '--dark', '-N']
            if flag:
                args.append(flag)
            args.extend(map(str, paths))
            s.proc = pexpect.spawn(BINARY, args, cwd=s.tmp.name, env=s.env,
                                   dimensions=(40, 140), encoding=None)
            f = Frame(); f.feed(s.drain(2.5))
            active = next(p for p in paths if p.name in screen(f).splitlines()[-1])
            other = next(p for p in paths if p != active)
            keys(s, [b'/', b'needle', b'\r'], f)
            f.feed(s.drain(.7))
            if flag:
                for label in ('left needle again', 'right needle again'):
                    y, x = f.find(label)
                    x += label.index('needle')
                    assert f.background(y, x) == match_bg, (flag, label, f.background(y, x))
            for k in (b'n', b'n', b'N'):
                keys(s, [k], f)
                assert active.name in screen(f).splitlines()[-1], screen(f)
            keys(s, [b'g', b'z' if flag else b'n'], f)
            assert other.name in screen(f).splitlines()[-1], screen(f)
            label = 'right needle again' if other == paths[1] else 'left needle again'
            y, x = f.find(label); x += label.index('needle')
            assert f.background(y, x) == match_bg, (flag, label, f.background(y, x))
            keys(s, [b'n', b'N', b's', b'r', b'X'], f)
            # Save only the active file. All selections must stay local.
            keys(s, [b':', b'w', b'\r'], f)
            assert b'needle' not in other.read_bytes(), other.read_bytes()
            assert active.read_bytes().count(b'needle') == 2, active.read_bytes()
            print(f'Global HX2 search / local n N s ({flag or "tabs"}): PASS', flush=True)


def quick_help():
    for profile, title in (('flow','Flow'), ('helix2','HX2'), ('helix','Helix'),
                           ('vim','Vim'), ('emacs','Emacs')):
        with Sandbox() as s:
            s.toml.write_text(f'input_mode = "{profile}"\nspellcheck_enable = false\n')
            f = Frame(); f.feed(s.start())
            assert 'F6 Help' in screen(f).splitlines()[-1], (profile, screen(f))
            f.feed(s.send(b'\x1b[17~', 1.2))
            assert f'{title} — Quick help' in screen(f) and 'Save file' in screen(f), (profile, screen(f))
            assert s.path.read_text() == 'calculate\n\n'
            print(f'{profile}: F6 quick help: PASS', flush=True)


if __name__ == '__main__':
    split_cycle()
    toml_indent()
    python_indent()
    global_search()
    quick_help()
