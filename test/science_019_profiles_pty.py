"""Candidate regression suite for shared profile behavior (Linux PTY).
Run with the newly compiled binary, not a previous release.
"""
import pexpect
from helix2_015_pty import Sandbox, Frame, screen, keys
from science_005_pty import BINARY
from helix2_018_pty import init_repo

PROFILES = ('flow', 'helix2', 'helix', 'vim', 'emacs')


def start(s, profile, home=False):
    s.toml.write_text(f'input_mode = "{profile}"\n')
    f = Frame()
    if home:
        s.proc = pexpect.spawn(BINARY, ['-X','--no-stdin','--dark','-N'],
                               cwd=str(s.root/'home'), env=s.env,
                               dimensions=(40,140), encoding=None)
        f.feed(s.drain(1.7))
    else:
        f.feed(s.start())
    return f


def git_menu():
    for profile, shortcut in (('flow',[b'\x1b[103;6u']), ('helix2',[b' ', b'g']), ('helix',[b' ', b'g'])):
        with Sandbox() as s:
            git = init_repo(s.root, 'Profile fixture')
            (s.root/'.gitignore').write_text('config/\nstate/\ncache/\nruntime/\nhome/\nbin/\nsample.txt\n')
            git('add','.gitignore'); git('commit','-qm','Ignore test harness files')
            f = start(s, profile)
            keys(s, shortcut, f)
            assert 'Git status' in screen(f) and 'Git log --oneline' in screen(f), (profile, screen(f))
            keys(s,[b'\r'],f)
            assert 'On branch science' in screen(f) and 'nothing to commit' in screen(f) and 'Git log --oneline' not in screen(f), (profile, screen(f))
            keys(s,[b'\x1b'],f)
            assert 'Git information (read-only)' not in screen(f), (profile, screen(f))
    print('Git menu: Flow, Helix2, Helix, replacement and Escape: PASS', flush=True)


def home_open():
    with Sandbox() as s:
        (s.root/'home'/'fixture').mkdir()
        (s.root/'home'/'fixture'/'target.txt').write_text('unique fixture\n')
        f = start(s, 'flow', home=True)
        keys(s,[b'\x1b[112;5u'],f)
        assert 'target.txt' in screen(f), screen(f)
        keys(s,[b'\x1b'],f)
        keys(s,[b'\x1b[111;5u'],f)
        assert 'open' in screen(f).lower(),screen(f)
    print('HOME file browsing without recursive index: PASS', flush=True)


def terminal():
    for profile, shortcut in (('flow',[b'\x1b[116;5u']), ('helix2',[b' ',b't']), ('helix',[b' ',b't'])):
        with Sandbox() as s:
            s.env['SHELL']='/bin/bash'
            f=start(s,profile)
            keys(s,shortcut,f)
            f.feed(s.drain(.7))
            f.feed(s.send(b"printf test > science-terminal-result\r",1.0))
            assert (s.root/'science-terminal-result').read_text()=='test', (profile,screen(f))
            f.feed(s.send(b'exit\r',.7))
    print('Terminal shortcuts, real shell: PASS', flush=True)


def splash_labels():
    for profile, label in zip(PROFILES, ('FLOW','HX2','HELIX','VIM','EMACS')):
        with Sandbox() as s:
            f=start(s,profile,home=True)
            assert label in screen(f).splitlines()[-1], (profile,screen(f))
    print('Five distinct profile names on start screen: PASS',flush=True)


if __name__=='__main__':
    for test in (git_menu,home_open,terminal,splash_labels): test()
