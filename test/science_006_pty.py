"""Linux terminal spell-check integration tests; requires Python and pexpect.
Run: python test/science_006_pty.py zig-out/bin/flow
"""
from science_005_pty import Sandbox, rendered_text
import concurrent.futures

MARK = '•'.encode()
COLOR = b'\x1b[38;2;183;123;101m'

def check_marks(suffix, text, count, config=''):
    with Sandbox() as s:
        s.path = s.root / ('sample' + suffix)
        s.path.write_text(text)
        s.toml.write_text('input_mode = "science"\n' + config)
        out = s.start() + s.drain(2)
        assert s.proc.isalive()
        assert out.count(MARK) == count, (suffix, out.count(MARK), count)
        assert (COLOR in out) == (count > 0)
        assert s.path.read_text() == text
        if 'spellcheck_enable = false' in config:
            assert not list((s.root/'cache').rglob('*.dic'))

def actions():
    with Sandbox() as s:
        s.toml.write_text('input_mode = "science"\n')
        s.path.write_text('enviromental\n')
        s.start(); s.drain(1)
        _, out = s.palette('spelling suggestions','science')
        assert b'environmental' in rendered_text(out + s.drain(2))
        s.send(b'\x1b')
        _, out = s.palette('add word at cursor','science')
        s.drain(2)
        assert 'enviromental' in (s.settings/'spell-user.txt').read_text().splitlines()
        assert s.path.read_text() == 'enviromental\n'
        s.proc.close(force=True); s.proc = None
        out = s.start() + s.drain(2)
        assert COLOR not in out, 'user dictionary not applied after restart'

def custom_dictionary():
    with Sandbox() as s:
        d = s.settings/'dictionaries'; d.mkdir()
        (d/'science.aff').write_text('SET UTF-8\n')
        (d/'science.dic').write_text('1\nflowzscience\n')
        s.toml.write_text('input_mode = "science"\nspellcheck_languages = ["science"]\n')
        s.path.write_text('flowzscience\nunknownzzzz\n')
        out = s.start() + s.drain(2)
        assert out.count(MARK) == 1, out.count(MARK)
        assert COLOR in out

if __name__ == '__main__':
    tests = [
        ('Polish and English', lambda: check_marks('.txt', 'environmental monitoring\nśrodowisko przyrodnicze\nenviromental\nśrodowisok\nhttps://exampel.zzz flowz_variable\n', 2)),
        ('Markdown prose, inline code and fences', lambda: check_marks('.md', '# Environmental monitoring\nśrodowisok\n`unrecognizzed`\n```python\nwrongg = "badwordz"\n```\n[valid link](https://baddzz.zzz)\n', 1)),
        ('Python comments and strings', lambda: check_marks('.py', 'wrongg = "badwordz"\n# enviromental\n', 2)),
        ('Disabled', lambda: check_marks('.txt', 'enviromental\n', 0, 'spellcheck_enable = false\n')),
        ('Suggestions and persistent user dictionary', actions),
        ('Additional dictionary', custom_dictionary),
    ]
    def run(test):
        name, fn = test; fn(); return name + ': PASS'
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
        for result in pool.map(run, tests): print(result, flush=True)
