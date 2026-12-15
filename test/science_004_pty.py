"""Terminal tests for buffer completion, with an optional local mock LSP.

Run: python test/science_004_pty.py zig-out/bin/flow
Requires pexpect. No real language server, network or user configuration is used.
"""
import concurrent.futures
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time

import pexpect

BINARY = str(Path(sys.argv[1] if len(sys.argv) > 1 else 'zig-out/bin/flow').resolve())

MOCK_LSP = r'''#!/usr/bin/python3
import json, sys, time

def send(message):
    body = json.dumps(message).encode()
    sys.stdout.buffer.write(b'Content-Length: ' + str(len(body)).encode() + b'\r\n\r\n' + body)
    sys.stdout.buffer.flush()

while True:
    headers = {}
    while True:
        line = sys.stdin.buffer.readline()
        if not line:
            sys.exit(0)
        if not line.strip():
            break
        k, v = line.decode().split(':', 1)
        headers[k.lower()] = v.strip()
    message = json.loads(sys.stdin.buffer.read(int(headers['content-length'])))
    method = message.get('method')
    if method == 'exit':
        sys.exit(0)
    if 'id' not in message or method is None:
        continue
    if method == 'initialize':
        result = {'capabilities': {'textDocumentSync': 1, 'completionProvider': {'triggerCharacters': ['.'], 'resolveProvider': False}}}
    elif method == 'textDocument/completion':
        with open('lsp-requests.txt', 'a') as log:
            log.write('completion\n')
        time.sleep(0.35)
        result = [{'label': 'calibrate', 'kind': 1}, {'label': 'ca_remote', 'kind': 1}]
    else:
        result = None
    send({'jsonrpc': '2.0', 'id': message['id'], 'result': result})
'''


class Editor:
    def __init__(self, text, *, mode='science', config='', other=None, mock=False, suffix='.txt'):
        self.tmp = tempfile.TemporaryDirectory(prefix='science-004-')
        self.root = Path(self.tmp.name)
        self.path = self.root / ('sample' + suffix)
        self.path.write_bytes(text)
        self.original = text
        for name in ['config', 'state', 'cache', 'runtime', 'home', 'bin']:
            (self.root / name).mkdir(mode=0o700)
        settings = self.root / 'config' / 'flow-edu'
        settings.mkdir()
        (settings / 'config').write_text(f'input_mode "{mode}"\n' + config)
        env = os.environ.copy()
        env.update(HOME=str(self.root/'home'), XDG_CONFIG_HOME=str(self.root/'config'),
                   XDG_STATE_HOME=str(self.root/'state'), XDG_CACHE_HOME=str(self.root/'cache'),
                   XDG_RUNTIME_DIR=str(self.root/'runtime'), TERM='xterm-256color', COLORTERM='truecolor',
                   PATH=str(self.root/'bin') + ':/usr/bin:/bin')
        if mock:
            server = self.root/'bin'/'ty'
            server.write_text(MOCK_LSP)
            server.chmod(0o700)
        args = ['-X', '--no-stdin', '--dark', '-N']
        if other is not None:
            other_path = self.root/'other.txt'
            other_path.write_bytes(other)
            args += ['-s', str(self.path), str(other_path)]
        else:
            args += [str(self.path)]
        self.proc = pexpect.spawn(BINARY, args, cwd=self.tmp.name, env=env,
                                  dimensions=(32,120), encoding=None, timeout=5)
        self.log = self.drain(2 if mock else 1.4)
        assert self.proc.isalive(), self.log[-300:]
        if mode == 'science':
            self.send(b'j'); self.send(b'i')
        elif mode in ('vim', 'helix'):
            self.send(b'j'); self.send(b'i')
        else:
            self.send(b'\x1b[B'); self.send(b'\x1b[H')
        self.mode = mode

    def drain(self, duration=.25):
        output = b''
        deadline = time.monotonic() + duration
        while time.monotonic() < deadline:
            try:
                output += self.proc.read_nonblocking(65536, timeout=.05)
            except pexpect.TIMEOUT:
                pass
            except pexpect.EOF:
                break
        return output

    def send(self, keys, duration=.25):
        self.proc.send(keys)
        output = self.drain(duration)
        self.log += output
        assert self.proc.isalive(), self.log[-500:]
        return output

    def type(self, chars):
        out = b''
        for char in chars:
            out += self.send(char.encode())
        return out

    def save(self):
        if self.mode == 'flow':
            self.send(b'\x13', .5)
        else:
            self.send(b'\x1b', .35)
            self.send(b':'); self.send(b'w'); self.send(b'\r', .5)
        return self.path.read_bytes()

    def expect(self, expected):
        assert self.path.read_bytes() == self.original, 'unsaved edit changed disk'
        actual = self.save()
        assert actual == expected, (actual, expected, self.log[-600:])

    def __enter__(self):
        return self

    def __exit__(self, *_):
        if self.proc.isalive():
            self.proc.close(force=True)
        self.tmp.cleanup()


def basic():
    with Editor(b'calculate calculate_mean calculation\n\n') as e:
        assert b'completion' not in e.type('c')
        assert b'completion' in e.type('a')
        e.send(b'\t'); e.send(b'\r')
        e.expect(b'calculate calculate_mean calculation\ncalculate_mean\n')


def flow_mode():
    with Editor(b'calculate\n\n', mode='flow') as e:
        assert b'completion' in e.type('ca')
        e.send(b'\t'); e.send(b'\r')
        e.expect(b'calculate\ncalculate\n')


def unicode_words():
    with Editor('żółć gęślą\n\n'.encode()) as e:
        assert b'completion' not in e.type('ż')
        assert b'completion' in e.type('ó')
        e.type('ł'); e.send(b'\r')
        e.expect('żółć gęślą\nżółć\n'.encode())


def continued_typing():
    with Editor(b'calculate\n\n') as e:
        e.type('calc'); e.send(b'\r')
        e.expect(b'calculate\ncalculate\n')


def escape_cancel():
    with Editor(b'calculate\n\n') as e:
        e.type('ca'); e.send(b'\x1b'); e.type('z')
        e.expect(b'calculate\ncaz\n')


def space_cancel():
    with Editor(b'calculate\n\n') as e:
        e.type('ca v')
        e.expect(b'calculate\nca v\n')


def python_without_lsp():
    with Editor(b'# calculate\n\n', suffix='.py') as e:
        assert b'completion' in e.type('ca')
        e.send(b'\r')
        e.expect(b'# calculate\ncalculate\n')


def punctuation_cancel():
    with Editor(b'calculate\n\n') as e:
        e.type('ca!x')
        e.expect(b'calculate\nca!x\n')


def threshold():
    with Editor(b'calculate\n\n', config='completion_min_chars 3\n') as e:
        assert b'completion' not in e.type('ca')
        assert b'completion' in e.type('l')
        e.send(b'\r')
        e.expect(b'calculate\ncalculate\n')


def manual():
    with Editor(b'calculate\n\n', config='completion_trigger "manual"\n') as e:
        assert b'completion' not in e.type('ca')
        assert b'completion' in e.send(b'\x18', .5)
        e.send(b'\r')
        e.expect(b'calculate\ncalculate\n')


def reverse_tab():
    with Editor(b'calculate calculate_mean calculation\n\n') as e:
        e.type('ca'); e.send(b'\t'); e.send(b'\x1b[Z'); e.send(b'\r')
        e.expect(b'calculate calculate_mean calculation\ncalculate\n')


def other_buffer():
    with Editor(b'\n\n', other=b'cactus\n') as e:
        assert b'completion' in e.type('ca')
        e.send(b'\r')
        e.expect(b'\ncactus\n')


def priority():
    with Editor(b'calibrate\n\n', other=b'cactus calibrate\n') as e:
        e.type('ca'); e.send(b'\r')
        e.expect(b'calibrate\ncalibrate\n')


def priority_and_dedup():
    with Editor(b'calibrate\n\n', other=b'calibrate cactus\n') as e:
        e.type('ca'); e.send(b'\t'); e.send(b'\r')
        e.expect(b'calibrate\ncactus\n')


def reversed_priority():
    with Editor(b'calibrate\n\n', other=b'cactus\n', config='completion_sources ["open_buffers","buffer"]\n') as e:
        e.type('ca'); e.send(b'\r')
        e.expect(b'calibrate\ncactus\n')


def disabled():
    with Editor(b'calculate\n\n', config='completion_sources []\n') as e:
        assert b'completion' not in e.type('ca')
        e.expect(b'calculate\nca\n')


def mock_lsp_merge():
    with Editor(b'calibrate\n\n', suffix='.py', mock=True) as e:
        # The local proposal is shown before the mock server's delayed response.
        assert b'completion' in e.type('ca')
        e.log += e.drain(1.0)
        assert (e.root/'lsp-requests.txt').exists(), e.log[-500:]
        # The first result is the buffer word. The duplicate from LSP is removed.
        e.send(b'\t'); e.send(b'\r')
        e.expect(b'calibrate\nca_remote\n')


def mock_lsp_only():
    with Editor(b'# comment\n\n', suffix='.py', mock=True) as e:
        e.type('ca'); e.log += e.drain(1.0)
        assert (e.root/'lsp-requests.txt').exists(), e.log[-500:]
        assert b'completion' in e.log
        e.send(b'\r')
        result = e.save()
        assert result in (b'# comment\ncalibrate\n', b'# comment\nca_remote\n'), result


def mock_lsp_cancel():
    with Editor(b'calibrate\n\n', suffix='.py', mock=True,
                config='completion_trigger "manual"\n') as e:
        e.type('ca'); e.send(b'\x18', .08); e.send(b'\x1b', .15)
        e.log += e.drain(.8)
        assert (e.root/'lsp-requests.txt').exists(), e.log[-500:]
        e.type('z')
        e.expect(b'calibrate\ncaz\n')


def main():
    version = subprocess.check_output([BINARY, '--version'])
    assert version.startswith(b'Flow Edu '), version
    assert tuple(map(int, version.split()[2].split(b'.'))) >= (0, 0, 4), version
    tests = [basic, flow_mode, unicode_words, continued_typing, escape_cancel, space_cancel,
             python_without_lsp, punctuation_cancel, threshold, manual, reverse_tab, other_buffer, priority, priority_and_dedup,
             reversed_priority, disabled, mock_lsp_merge, mock_lsp_only, mock_lsp_cancel]
    failed = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        futures = {pool.submit(test): test.__name__ for test in tests}
        for future in concurrent.futures.as_completed(futures):
            name = futures[future]
            try:
                future.result()
                print(f'{name}: PASS', flush=True)
            except Exception as err:
                failed.append(name)
                print(f'{name}: FAIL: {err!r}', flush=True)
    print(f'{len(tests)-len(failed)}/{len(tests)} tests passed', flush=True)
    if failed:
        raise SystemExit(1)


if __name__ == '__main__':
    main()
