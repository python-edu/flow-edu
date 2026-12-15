"""Repository context and consistent prefix-menu geometry, Linux PTY."""
import subprocess
from helix2_017_pty import git_action
from helix2_015_pty import Sandbox, Frame, screen, CONFIG, keys


def init_repo(path, message):
    path.mkdir(parents=True, exist_ok=True)
    def git(*args):
        return subprocess.check_output(['git', '-C', str(path), *args]).decode()
    git('init','-q','-b','science'); git('config','user.name','Test'); git('config','user.email','test@example.invalid')
    (path/'test.txt').write_text('alpha\n'); git('add','test.txt'); git('commit','-qm',message)
    return git


def external_repo():
    with Sandbox() as s:
        external=s.root/'home'/'helix-build'
        git=init_repo(external,'External repo commit')
        s.path=external/'test.txt'; s.toml.write_text(CONFIG)
        s.path.write_text('alpha\nchange\n')
        head=git('rev-parse','HEAD'); index=(external/'.git/index').read_bytes()
        f=Frame(); f.feed(s.start())
        git_action(s, f, 0)
        assert 'modified:   test.txt' in screen(f), screen(f)
        keys(s,[b'\x1b'],f); git_action(s, f, 1)
        assert 'External repo commit' in screen(f),screen(f)
        keys(s,[b'\r'],f)
        assert 'External repo commit' in screen(f) and '+alpha' in screen(f),screen(f)
        assert head==git('rev-parse','HEAD') and index==(external/'.git/index').read_bytes()
    with Sandbox() as s:
        init_repo(s.root,'Outer repo commit')
        nested=s.root/'inner'; init_repo(nested,'Inner repo commit')
        s.path=nested/'test.txt'; s.toml.write_text(CONFIG)
        f=Frame(); f.feed(s.start())
        git_action(s, f, 1)
        assert 'Inner repo commit' in screen(f) and 'Outer repo commit' not in screen(f),screen(f)
    print('Git: external and nested repository, status/log/show, read-only: PASS',flush=True)


def prefix_geometry():
    with Sandbox() as s:
        s.toml.write_text(CONFIG); s.path.write_text('alpha beta\nsecond\n')
        f=Frame(); f.feed(s.start())
        positions=[]
        for seq in ([b' '],[b'g'],[b'm']):
            keys(s,seq,f); f.feed(s.drain(.7))
            # The real border row contains the prefix title. Require the exact
            # fixed origin, including the small nested Git menu.
            y,x=f.find('prefix:')
            row=screen(f).splitlines()[y]
            left=next(j for j,c in enumerate(row) if j>=20 and c != ' ')
            corners=[(y,left)]
            positions.append(corners[0]); keys(s,[b'\x1b'],f)
        assert len(set(positions))==1 and positions[0][0]==8,positions
    print('Prefix menus Space, g, m: same origin: PASS',flush=True)

if __name__=='__main__':
    external_repo(); prefix_geometry()
