"""Linux terminal regression tests. Run with pexpect installed:

    python test/science_003_pty.py zig-out/bin/flow

Every editing test uses an isolated temporary file and configuration.
"""
import concurrent.futures
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time

import pexpect

BINARY = str(Path(sys.argv[1] if len(sys.argv) > 1 else 'zig-out/bin/flow').resolve())
CURSOR = re.compile(rb'\x1b\[(\d+);(\d+)H\x1b\[\?25h')


class Editor:
    def __init__(self, mode, text):
        self.tmp = tempfile.TemporaryDirectory(prefix='science-003-')
        self.root = Path(self.tmp.name)
        self.path = self.root / 'sample.txt'
        self.path.write_bytes(text)
        for name in ['config', 'state', 'cache', 'runtime', 'home']:
            (self.root / name).mkdir(mode=0o700)
        config = self.root / 'config' / 'flow-science'
        config.mkdir()
        (config / 'config').write_text(f'input_mode "{mode}"\n')
        env = os.environ.copy()
        env.update(HOME=str(self.root/'home'), XDG_CONFIG_HOME=str(self.root/'config'),
                   XDG_STATE_HOME=str(self.root/'state'), XDG_CACHE_HOME=str(self.root/'cache'),
                   XDG_RUNTIME_DIR=str(self.root/'runtime'), TERM='xterm-256color', COLORTERM='truecolor')
        self.proc = pexpect.spawn(BINARY, ['-X', '--no-stdin', '--dark', '-N', str(self.path)],
                                  cwd=self.tmp.name, env=env, dimensions=(32,120), encoding=None, timeout=5)
        self.log = self.drain(1.6)
        assert self.proc.isalive(), self.log[-300:]
        if mode == 'science':
            assert b'SCI' in self.log, self.log[-300:]

    def drain(self, duration=.3):
        output = b''
        deadline = time.monotonic() + duration
        while time.monotonic() < deadline:
            try:
                output += self.proc.read_nonblocking(65536, timeout=.08)
            except pexpect.TIMEOUT:
                pass
            except pexpect.EOF:
                break
        return output

    def send(self, keys, duration=.3):
        self.proc.send(keys)
        output = self.drain(duration)
        self.log += output
        assert self.proc.isalive(), self.log[-500:]
        return output

    def save(self):
        self.send(b':', .2)
        self.send(b'w', .25)
        self.send(b'\r', .5)
        return self.path.read_bytes()

    def cursor(self):
        matches = CURSOR.findall(self.log)
        return tuple(map(int, matches[-1])) if matches else None

    def __enter__(self):
        return self

    def __exit__(self, *_):
        if self.proc.isalive():
            self.proc.close(force=True)
        self.tmp.cleanup()


LINES = b''.join(f'line {i:03}\n'.encode() for i in range(1,111))
rows = LINES.splitlines(keepends=True)


def delete_case(case):
    name, mode, original, setup, selection, expected = case
    with Editor(mode, original) as e:
        if setup:
            e.send(setup)
        e.send(selection)
        assert e.path.read_bytes() == original, (name, 'selection changed disk')
        e.send(b'd')
        actual = e.save()
        assert actual == expected, (name, actual[:160], expected[:160], e.log[-350:])
    return name + ': PASS'


def cursor_case():
    with Editor('science', b'    alpha beta\n\nend\n') as e:
        assert e.cursor() == (2,8), e.cursor()
        e.send(b'g1'); assert e.cursor() == (2,12), e.cursor()
        e.send(b'g1'); assert e.cursor() == (2,12), e.cursor()
        e.send(b'g9'); assert e.cursor() == (2,22), e.cursor()
        e.send(b'g0'); assert e.cursor() == (2,8), e.cursor()
        e.send(b'\x1b[H'); assert e.cursor() == (2,12), e.cursor()
        e.send(b'j'); e.send(b'g1'); assert e.cursor() == (3,8), e.cursor()
    return 'g0/g9/g1/Home, repeated g1 and empty line: PASS'


def switch_case():
    with Editor('helix', b'one two three four five\n') as e:
        e.send(b':')
        assert b'Switch input mode' in e.send(b'Switch input mode', .5)
        assert b'SCI' in e.send(b'\r', .8)
        config = e.root / 'config' / 'flow-science' / 'config'
        assert 'input_mode "science"' in config.read_text()
        e.send(b'4w')
        e.send(b'd')
        assert e.save() == b'five\n'
    return 'runtime switch Helix to Science and persistent configuration: PASS'


def empty_case():
    with Editor('science', b'') as e:
        e.send(b'90x')
        assert e.save() == b''
    return 'empty document and count: PASS'


def main():
    version = subprocess.check_output([BINARY, '--version'])
    assert version.startswith(b'Flow Science '), version
    assert tuple(map(int, version.split()[2].split(b'.'))) >= (0, 0, 3), version
    print('version: PASS', flush=True)
    prose = b'one   two\tthree four five six\n'
    code = b'data.mean() + value other\n'
    unicode = 'żółć  gęślą\tjaźń — koń\n'.encode()
    cases = [
        ('5x from inside a line', 'science', LINES, b'jjll', b'5x', b''.join(rows[:2]+rows[7:])),
        ('5X from inside a line', 'science', LINES, b'jjjjjjll', b'5X', b''.join(rows[:2]+rows[7:])),
        ('multiple cursors', 'science', b'one\ntwo\nthree\n', b'C', b'x', b'three\n'),
        ('overflow count clamps', 'science', b'a\nb\nc\n', b'', b'99999999999999999999999999999999999999x', b''),
        ('9x', 'science', LINES, b'', b'9x', b''.join(rows[9:])),
        ('90x', 'science', LINES, b'', b'90x', b''.join(rows[90:])),
        ('19x', 'science', LINES, b'', b'19x', b''.join(rows[19:])),
        ('5X clamps at BOF', 'science', LINES, b'jll', b'5X', b''.join(rows[2:])),
        ('5x clamps at EOF without newline', 'science', b'first\nsecond\nlast', b'jll', b'5x', b'first\n'),
        ('x blank line', 'science', b'first\n\nlast\n', b'j', b'x', b'first\nlast\n'),
        ('repeated x replaces at next line', 'science', LINES, b'', b'xx', rows[0]+b''.join(rows[2:])),
        ('4w includes all words and whitespace', 'science', prose, b'', b'4w', b'five six\n'),
        ('4b backwards', 'science', prose, b'g9', b'4b', b'one   two\t\n'),
        ('4w starting within word', 'science', prose, b'l', b'4w', b'ofive six\n'),
        ('2b starting within word', 'science', b'one two three four five\n', b'g9hh', b'2b', b'one two three ve\n'),
        ('Unicode combining marks', 'science', 'ála  kot   żółć koń\n'.encode(), b'', b'3w', 'koń\n'.encode()),
        ('4W includes punctuation in WORD', 'science', code, b'', b'4W', b''),
        ('4B backwards WORDs', 'science', code, b'g9', b'4B', b'\n'),
        ('4w separates punctuation', 'science', code, b'', b'4w', b'+ value other\n'),
        ('Unicode words, tabs and punctuation', 'science', unicode, b'', b'4w', 'koń\n'.encode()),
        ('count across empty line', 'science', b'one\n\n two three four five\n', b'', b'4w', b'five\n'),
        ('vg9 to physical end', 'science', b'    alpha beta\nnext\n', b'g1ll', b'vg9', b'    al\nnext\n'),
        ('vg0 to physical start', 'science', b'    alpha beta\nnext\n', b'g1ll', b'vg0', b'ha beta\nnext\n'),
        ('vg1 to first nonblank', 'science', b'    alpha beta\nnext\n', b'g1ll', b'vg1', b'    ha beta\nnext\n'),
        ('v4w extends selection', 'science', prose, b'', b'v4w', b'five six\n'),
        ('Vim x unchanged', 'vim', b'abc\n', b'', b'x', b'bc\n'),
        # Helix count moves then selects only the final word, unlike Science.
        ('Helix 4w unchanged', 'helix', prose, b'', b'4w', b'one   two\tthree five six\n'),
    ]
    # Vim x already performs the edit; don't send a subsequent d.
    vim_case = cases.pop(-2)
    with Editor('vim', vim_case[2]) as e:
        e.send(b'x'); assert e.save() == vim_case[-1], e.log[-300:]
    print('Vim x unchanged: PASS', flush=True)
    failed = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        jobs = {pool.submit(delete_case, c): c[0] for c in cases}
        jobs[pool.submit(cursor_case)] = 'line boundaries'
        jobs[pool.submit(switch_case)] = 'runtime switch'
        jobs[pool.submit(empty_case)] = 'empty document'
        for job in concurrent.futures.as_completed(jobs):
            try:
                print(job.result(), flush=True)
            except Exception as exc:
                print(jobs[job] + ': FAIL ' + repr(exc), flush=True)
                failed.append(jobs[job])
    if failed:
        raise SystemExit('Failed: ' + ', '.join(failed))


if __name__ == '__main__':
    main()
