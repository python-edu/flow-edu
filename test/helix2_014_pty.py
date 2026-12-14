"""Final input profile labels and callable metadata on local completion items."""
import shutil
from science_005_pty import Sandbox
from science_004_pty import MOCK_LSP
from helix2_009_render import Frame
from helix2_010_pty import screen
from helix2_012_pty import CONFIG, keys, save


def profile_labels():
    with Sandbox() as s:
        f = Frame(); f.feed(s.start())
        for profile, label in [('flow','FLOW'), ('helix2','HX2'), ('helix','HELIX'), ('vim','VIM'), ('emacs','EMACS'), ('flow','FLOW')]:
            if profile != 'flow' or label in getattr(f, 'seen', []):
                f.feed(s.send(b'\x1bOS', .8))
                assert f'input_mode "{profile}"' in s.native.read_text(), profile
            assert label in screen(f).splitlines()[-1].split(), (profile, screen(f).splitlines()[-1])
            f.seen = getattr(f,'seen',[]) + [label]
    print('F4: five actual profile labels and saved configuration: PASS', flush=True)


def local_completion(kind, expected):
    with Sandbox() as s:
        s.toml.write_text(CONFIG)
        s.path = s.root/'sample.py'; original = 'calculate = 1\n\n'; s.path.write_text(original)
        if kind is not None:
            server = s.root/'bin'/'ty'
            server.write_text(MOCK_LSP.replace("[{'label': 'calibrate', 'kind': 1}, {'label': 'ca_remote', 'kind': 1}]", repr([{'label': 'calculate', 'kind': kind}])))
            server.chmod(0o700)
        f = Frame(); f.feed(s.start()); f.feed(s.drain(1))
        keys(s, [b'j', b'i', b'c', b'a', b'\t'], f); f.feed(s.drain(3))
        if kind in (2,3):
            assert ('method' if kind == 2 else 'function') in screen(f), screen(f)
        assert 'completion' in screen(f).splitlines()[-1], screen(f)
        keys(s, [b'\r', b'Z'], f); save(s)
        assert s.path.read_text() == original[:-1] + expected + '\n', (kind, s.path.read_text())
    print(f'local duplicate, LSP kind {kind}: PASS', flush=True)


def real_local_function():
    ty = shutil.which('ty'); assert ty
    with Sandbox() as s:
        (s.root/'bin'/'ty').symlink_to(ty)
        s.toml.write_text(CONFIG)
        s.path = s.root/'sample.py'
        original = 'def calculate_mean(values):\n    return sum(values) / len(values)\n\n'
        s.path.write_text(original)
        f = Frame(); f.feed(s.start()); f.feed(s.drain(2))
        keys(s, [b'2', b'j', b'i'] + [ch.encode() for ch in 'calculate_m'] + [b'\t'], f)
        f.feed(s.drain(3))
        assert 'function' in screen(f), screen(f)
        keys(s, [b'\r', b'Z'], f); save(s)
        assert s.path.read_text() == original[:-1] + 'calculate_mean(Z)\n', s.path.read_text()
    print('actual ty: function declared in current module: PASS', flush=True)

if __name__ == '__main__':
    profile_labels()
    for kind in (3, 2, 7, 6, None):
        local_completion(kind, 'calculate(Z)' if kind in (2,3) else 'calculateZ')
    real_local_function()
