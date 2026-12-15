"""Acceptance tests for 0.0.20 candidate. Run only on a newly built binary."""
from science_019_profiles_pty import start
from helix2_015_pty import Sandbox, keys, screen


def picker():
    for profile, current, home in (
        ('flow', [b'\x1b[112;5u'], [b'\x1b[111;5u']),
        ('helix2', [b' ', b'f'], [b' ', b'F']),
        ('helix', [b' ', b'f'], [b' ', b'F']),
    ):
        with Sandbox() as s:
            (s.root/'course').mkdir()
            (s.root/'course'/'python_install.md').write_text('UNIQUE CURRENT PREVIEW\n')
            (s.root/'home'/'python_home.txt').write_text('UNIQUE HOME PREVIEW\n')
            f = start(s, profile)
            keys(s,current,f); f.feed(s.send(b'python_inst',1.5))
            assert 'python_install.md' in screen(f) and 'UNIQUE CURRENT PREVIEW' in screen(f), (profile,screen(f))
            keys(s,[b'\r'],f); f.feed(s.drain(.7))
            assert 'UNIQUE CURRENT PREVIEW' in screen(f), (profile,screen(f))
            keys(s,home,f); f.feed(s.send(b'python_home',1.5))
            assert 'python_home.txt' in screen(f) and 'UNIQUE HOME PREVIEW' in screen(f), (profile,screen(f))
            # The previously opened file remains visible in the tab strip;
            # only the actual picker rows must exclude it.
            visible = screen(f).splitlines()[4:-4]
            assert not any('python_install.md' in row for row in visible), (profile,screen(f))
            keys(s,[b'\x1b'],f)
            assert 'UNIQUE HOME PREVIEW' not in screen(f), (profile,screen(f))
    print('File picker: current and home, contiguous query, preview, Enter, Escape: PASS',flush=True)


def new_file():
    with Sandbox() as s:
        f=start(s,'flow')
        keys(s,[b'\x1b[110;5u'],f)
        f.feed(s.send(b'analysis.py',.7))
        keys(s,[b'\r'],f); f.feed(s.drain(.7))
        assert 'analysis.py' in screen(f) and 'Untitled-' not in screen(f),screen(f)
        assert not (s.root/'analysis.py').exists()
        keys(s,[b'\x1b[115;5u'],f); f.feed(s.drain(.7))
        assert (s.root/'analysis.py').exists(),screen(f)
    print('Named Python buffer and save: PASS',flush=True)


def home_content_guard():
    with Sandbox() as s:
        f=start(s,'flow',home=True)
        keys(s,[b'\x1b[102;6u'],f)
        assert 'Choose a project folder' in screen(f),screen(f)
        assert not list((s.root/'home').iterdir()),screen(f)
    print('HOME content search does not enter file creation: PASS',flush=True)


if __name__ == '__main__':
    for test in (picker,new_file,home_content_guard): test()


def scope_switch_and_startup():
    with Sandbox() as s:
        f = start(s, 'flow', home=True)
        for label, key in (('Open file (current directory)', 'ctrl+p'), ('Open file (Home)', 'ctrl+o'), ('New file', 'ctrl+n'), ('Open terminal', 'ctrl+t')):
            assert any(label in row and key in row for row in screen(f).splitlines()), (label, screen(f))
        keys(s,[b'\x1b[21~', b'\x1b[C'],f)
        assert 'File' in screen(f), screen(f)
        keys(s,[b'\x1b'],f)
    with Sandbox() as s:
        (s.root/'one.txt').write_text('cwd-test-preview\n')
        (s.root/'home'/'two.txt').write_text('home-test-preview\n')
        f=start(s,'flow')
        keys(s,[b'\x1b[112;5u'],f); f.feed(s.send(b'one.txt',.8))
        assert 'cwd-test-preview' in screen(f),screen(f)
        f.feed(s.send(b'\x1bs',.8))
        assert 'Open file [Home]' in screen(f) and 'cwd-test-preview' not in screen(f),screen(f)
        f.feed(s.send(b'\x1b[97;5u',.3)); f.feed(s.send(b'two.txt',.8))
        assert 'home-test-preview' in screen(f),screen(f)
    print('Scope toggle and current startup hints: PASS',flush=True)


def content_shared():
    for profile, shortcut in (('flow',[b'\x1b[102;6u']),('helix2',[b' ',b'/']),('helix',[b' ',b'/'])):
        with Sandbox() as s:
            (s.root/'nested').mkdir()
            (s.root/'nested'/'target.py').write_text('before = 1\nunique_needle = 3\nafter = 2\n')
            f=start(s,profile)
            keys(s,shortcut,f);f.feed(s.send(b'unique_needle',1.8))
            assert 'target.py:2' in screen(f) and 'before = 1' in screen(f) and 'after = 2' in screen(f),(profile,screen(f))
            keys(s,[b'\r'],f);f.feed(s.drain(.7))
            assert 'Ln 2,' in screen(f) and 'target.py' in screen(f),(profile,screen(f))
    print('Content picker: shared preview, location, Enter: PASS',flush=True)

if __name__ == '__main__':
    scope_switch_and_startup()
    content_shared()
