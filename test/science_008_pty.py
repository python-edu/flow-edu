"""Delimited text integration checks (Linux PTY, pexpect).

    python test/science_008_pty.py zig-out/bin/flow

The tests assert terminal positions and compare actual saved bytes. All files
and settings are isolated in temporary directories.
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
CSI = re.compile(rb'\x1b\[[0-9;:?]*[a-zA-Z~]')
CURSOR = re.compile(rb'\x1b\[(\d+);(\d+)H\x1b\[\?25h')
DATA = b'id,name,value\n1,Krakow,10\n123,Oslo,2\n'


def plain(output):
    return CSI.sub(b'', output)


class Editor:
    def __init__(self, data, *, suffix='.csv', mode='science', config='', size=(25, 100)):
        self.tmp = tempfile.TemporaryDirectory(prefix='science-008-')
        self.root = Path(self.tmp.name)
        self.path = self.root / ('sample' + suffix)
        self.path.write_bytes(data)
        self.original = data
        for name in ['config', 'cache', 'state', 'home', 'runtime']:
            (self.root / name).mkdir(mode=0o700)
        settings = self.root / 'config' / 'flow-science'
        settings.mkdir()
        (settings / 'config.toml').write_text(
            f'input_mode = "{mode}"\nspellcheck_enable = false\n' + config
        )
        env = os.environ.copy()
        env.update(HOME=str(self.root/'home'), XDG_CONFIG_HOME=str(self.root/'config'),
                   XDG_CACHE_HOME=str(self.root/'cache'), XDG_STATE_HOME=str(self.root/'state'),
                   XDG_RUNTIME_DIR=str(self.root/'runtime'), TERM='xterm-256color', COLORTERM='truecolor')
        self.proc = pexpect.spawn(BINARY, ['-X', '--no-stdin', '--dark', '-N', str(self.path)],
                                  env=env, cwd=str(self.root), dimensions=size, encoding=None, timeout=5)
        self.mode = mode
        self.log = self.drain(1.7)
        assert self.proc.isalive(), self.log[-500:]

    def drain(self, duration=.35):
        out = b''
        deadline = time.monotonic() + duration
        while time.monotonic() < deadline:
            try:
                out += self.proc.read_nonblocking(65536, timeout=.07)
            except pexpect.TIMEOUT:
                pass
            except pexpect.EOF:
                break
        return out

    def send(self, keys, duration=.35):
        self.proc.send(keys)
        out = self.drain(duration)
        self.log += out
        assert self.proc.isalive(), self.log[-500:]
        return out

    def command(self, name):
        self.send(b':' if self.mode != 'flow' else b'\x1b[112;6u')
        self.send(name.encode())
        return self.send(b'\r', .65)

    def cursor(self):
        return tuple(map(int, CURSOR.findall(self.log)[-1]))

    def initial(self):
        return plain(self.log.split(b'\x1b[?2026l', 1)[0])

    def mouse(self, x, y):
        return self.send(f'\x1b[<0;{x};{y}M\x1b[<0;{x};{y}m'.encode())

    def save(self):
        if self.mode == 'flow':
            self.send(b'\x13', .65)
        else:
            self.send(b'\x1b')
            self.command('w')
        return self.path.read_bytes()

    def expect(self, data):
        assert self.path.read_bytes() == self.original, 'unsaved edit changed disk'
        actual = self.save()
        assert actual == data, (actual, data, self.log[-300:])

    def __enter__(self):
        return self

    def __exit__(self, *_):
        if self.proc.isalive():
            self.proc.close(force=True)
        self.tmp.cleanup()


def normal_alignment():
    with Editor(DATA) as e:
        for row in [b'id ,name  ,value', b'1  ,Krakow,10', b'123,Oslo  ,2']:
            assert row in e.initial(), e.initial()[:1200]
        e.send(b'j'); e.send(b'l')
        assert e.cursor() == (3, 11), e.cursor()
        e.command('csv')
        assert e.cursor() == (3, 9), e.cursor()
        e.command('csv')
        assert e.cursor() == (3, 11), e.cursor()
        e.expect(DATA)


def keyboard_edit():
    with Editor(DATA) as e:
        e.send(b'jll')
        assert e.cursor() == (3, 12), e.cursor()
        e.send(b'iZ')
        e.expect(DATA.replace(b'1,Krakow', b'1,ZKrakow'))


def mouse_edit():
    with Editor(DATA, mode='flow') as e:
        e.mouse(12, 3)
        assert e.cursor() == (3, 12), e.cursor()
        e.send(b'Z')
        e.expect(DATA.replace(b'1,Krakow', b'1,ZKrakow'))


def padding_click():
    with Editor(DATA, mode='flow') as e:
        e.mouse(9, 3)
        assert e.cursor() == (3, 11), e.cursor()
        e.send(b'Z')
        e.expect(DATA.replace(b'1,Krakow', b'1Z,Krakow'))


def selection_delete():
    with Editor(DATA) as e:
        e.send(b'j'); e.send(b'vll'); e.send(b'd')
        e.expect(DATA.replace(b'1,Krakow', b'rakow'))


def copy_paste():
    for settings in ('', 'csv_table_view = false\n'):
        with Editor(DATA, config=settings) as e:
            # Science/Helix's inclusive selection contains actual bytes "1,".
            # Paste-after on an end-of-line selection inserts on the next row.
            e.send(b'j'); e.send(b'vl'); e.send(b'y')
            e.send(b'g9'); e.send(b'p')
            e.expect(DATA.replace(b'123,Oslo,2', b'1,123,Oslo,2'))


def tsv():
    data = b'id\tname\n1\tA\n123\tLong\n'
    with Editor(data, suffix='.tsv') as e:
        assert '1  ⇥   A'.encode() in e.initial()
        e.send(b'jll')
        assert e.cursor() == (3, 15), e.cursor()
        e.send(b'iZ')
        e.expect(data.replace(b'1\tA', b'1\tZA'))
    with Editor(data, suffix='.tsv', config='csv_tab_marker = "|"\n') as e:
        assert b'1  |   A' in e.initial()
        e.expect(data)


def quoted_unicode_crlf():
    data = 'id;name;note\r\n1;"Łódź;PL";\r\n123;"a""b";x\r\n'.encode()
    with Editor(data) as e:
        assert '1  ;"Łódź;PL";'.encode() in e.initial(), e.initial()[:1300]
        assert b'123;"a""b"   ;x' in e.initial(), e.initial()[:1300]
        e.send(b'jlll'); e.send(b'iZ')
        e.expect(data.replace('Łódź'.encode(), 'ZŁódź'.encode()))


def manual_separator():
    data = b'id^name\n1^A\n123^Long\n'
    with Editor(data) as e:
        assert b'1^A' in e.initial()
        e.command('csv-separator'); e.send(b'^'); e.send(b'\r')
        e.send(b'j'); e.send(b'l')
        assert e.cursor() == (3, 11), e.cursor()
        e.command('csv-separator'); e.send(b'auto'); e.send(b'\r')
        assert e.cursor() == (3, 9), e.cursor()
        e.expect(data)
    with Editor(data, config='csv_separator = "^"\n') as e:
        assert b'1  ^A' in e.initial()
        e.expect(data)


def other_delimited():
    with Editor(DATA, suffix='.txt') as e:
        assert b'1,Krakow,10' in e.initial()
        e.command('csv'); e.send(b'j'); e.send(b'l')
        assert e.cursor() == (3, 11), e.cursor()
        e.expect(DATA)


def fallback():
    for data in [b'id,note\n1,"hello\nworld"\n123,x\n', b'a,b;c\n1,2;3\n',
                 b'id,name\n1,A\n123,Long\n' + b'9,X\n' * 2048]:
        with Editor(data) as e:
            assert b'1,' in e.initial(), e.initial()[:1300]
            e.send(b'j'); e.send(b'l')
            assert e.cursor() == (3, 9), e.cursor()
            e.expect(data)
    with Editor(DATA, config='csv_table_view = false\n') as e:
        assert b'1,Krakow,10' in e.initial()
        e.expect(DATA)


def horizontal_scroll():
    data = b'id,value\n1,a\n' + b'2'*120 + b',b\n'
    with Editor(data, size=(25, 60)) as e:
        e.send(b'jll')
        r, c = e.cursor()
        assert r == 3 and c >= 55, (r, c)
        e.send(b'iZ')
        e.expect(data.replace(b'1,a', b'1,Za'))


def undo_after_toggle():
    with Editor(DATA) as e:
        e.send(b'jlliZ'); e.send(b'\x1b')
        e.command('csv'); e.command('csv'); e.send(b'u')
        e.expect(DATA)


def main():
    assert subprocess.check_output([BINARY, '--version']).startswith(b'Flow Science 0.0.8')
    cases = [normal_alignment, keyboard_edit, mouse_edit, padding_click, selection_delete,
             copy_paste, tsv, quoted_unicode_crlf, manual_separator, other_delimited, fallback,
             horizontal_scroll, undo_after_toggle]
    def run(case):
        case()
        return case.__name__ + ': PASS'
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
        futures = {pool.submit(run, case): case.__name__ for case in cases}
        failed = 0
        for f in concurrent.futures.as_completed(futures):
            try:
                print(f.result(), flush=True)
            except Exception as exc:
                failed += 1
                print(futures[f] + ': FAIL ' + repr(exc)[:800], flush=True)
        assert not failed, f'{failed} tests failed'


if __name__ == '__main__':
    main()
