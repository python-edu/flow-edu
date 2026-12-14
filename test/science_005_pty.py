"""Linux CLI and terminal regression tests. Requires Python 3.11+ and pexpect.
Run: python test/science_005_pty.py zig-out/bin/flow
Uses temporary configuration; no installed tools or network are needed.
"""
import concurrent.futures
import os
import re
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import tomllib

import pexpect

def rendered_text(data):
    # Ignore escape sequences and space positioning in differential frames.
    return re.sub(rb'\x1b\[[0-9;:?]*[a-zA-Z~]', b'', data).replace(b' ', b'')


BINARY = str(Path(sys.argv[1] if len(sys.argv) > 1 else 'zig-out/bin/flow').resolve())


class Sandbox:
    def __init__(self):
        self.tmp = tempfile.TemporaryDirectory(prefix='science-005-')
        self.root = Path(self.tmp.name)
        for name in ['config', 'state', 'cache', 'runtime', 'home', 'bin']:
            (self.root / name).mkdir(mode=0o700)
        self.settings = self.root / 'config' / 'flow-science'
        self.settings.mkdir()
        self.toml = self.settings / 'config.toml'
        self.native = self.settings / 'config'
        self.path = self.root / 'sample.txt'
        self.path.write_text('calculate\n\n')
        self.env = {k:v for k,v in os.environ.items() if not k.startswith(('FLOW_', 'DEV_FLOW_'))}
        self.env.update(HOME=str(self.root/'home'), XDG_CONFIG_HOME=str(self.root/'config'),
                        XDG_STATE_HOME=str(self.root/'state'), XDG_CACHE_HOME=str(self.root/'cache'),
                        XDG_RUNTIME_DIR=str(self.root/'runtime'), TERM='xterm-256color',
                        COLORTERM='truecolor', PATH=str(self.root/'bin') + ':/usr/bin:/bin')
        self.proc = None

    def cli(self, *args, check=True):
        return subprocess.run([BINARY, *args], env=self.env, cwd=self.root, capture_output=True,
                              check=check, timeout=15)

    def report(self, *args):
        return self.cli('--health', *args).stdout.decode()

    def start(self):
        self.proc = pexpect.spawn(BINARY, ['-X','--no-stdin','--dark','-N',str(self.path)],
                                  cwd=self.tmp.name, env=self.env, dimensions=(40,140), encoding=None)
        return self.drain(1.7)

    def drain(self, duration=.4):
        output = b''
        end = time.monotonic() + duration
        while time.monotonic() < end:
            try:
                output += self.proc.read_nonblocking(65536, timeout=.05)
            except pexpect.TIMEOUT:
                pass
            except pexpect.EOF:
                break
        return output

    def send(self, keys, duration=.4):
        self.proc.send(keys)
        return self.drain(duration)

    def palette(self, name, mode):
        self.send(b'\x1b[112;6u' if mode=='flow' else b':')
        menu = self.send(name.encode(), .55)
        return menu, self.send(b'\r', 1)

    def __enter__(self):
        return self

    def __exit__(self, *_):
        if self.proc is not None:
            self.proc.close(force=True)
        self.tmp.cleanup()


def cli_defaults():
    with Sandbox() as s:
        report = s.report()
        assert 'TOML: not present (optional)' in report
        assert 'Completion minimum: 2' in report
        assert 'Configured language server: ty' in report
        assert 'Configured formatter: ruff' in report
        assert 'Spell checking: built-in Hunspell (enabled)' in report
        assert not s.toml.exists()
        assert s.cli('--config-path').stdout.decode().strip() == str(s.toml)
        defaults = s.cli('--default-config').stdout
        parsed = tomllib.loads(defaults.decode())
        assert parsed['completion_min_chars'] == 2
        assert parsed['theme'] == 'onedark-science'
        s.toml.write_bytes(defaults)
        assert 'TOML: loaded' in s.report()
        assert 'Language: rust' in s.report('rust')
        assert s.cli('--health', 'not_a_language', check=False).returncode != 0
        assert s.cli('--health', 'python', 'rust', check=False).returncode != 0


def precedence_and_invalid():
    with Sandbox() as s:
        s.native.write_text('completion_min_chars 4\n')
        s.toml.write_text('completion_min_chars = 3 # comment\ncompletion_sources = ["open_buffers", "buffer"]\n')
        report = s.report()
        assert 'Completion minimum: 3' in report
        assert 'Completion sources: open_buffers buffer' in report
        s.toml.write_text('completion_min_chars = 5\nunknown = true\n')
        report = s.report()
        assert 'TOML: invalid or unreadable (ignored)' in report
        assert 'Completion minimum: 4' in report
        s.toml.unlink()
        assert 'Completion minimum: 4' in s.report()


def tool_presence():
    with Sandbox() as s:
        s.env['PATH'] = str(s.root/'bin')
        assert 'ty (not found; optional)' in s.report()
        tool = s.root/'bin'/'ty'
        marker = s.root/'executed'
        tool.write_text(f'#!/bin/sh\ntouch {marker}\n')
        tool.chmod(0o700)
        assert 'ty (available on PATH)' in s.report()
        assert not marker.exists(), 'health must not run tools'


def editor_override():
    with Sandbox() as s:
        s.native.write_text('completion_min_chars 4\ninput_mode "science"\n')
        override = 'completion_min_chars = 3\n# keep this comment\n'
        s.toml.write_text(override)
        s.start()
        s.send(b'j'); s.send(b'i')
        assert b'completion' not in s.send(b'c')
        assert b'completion' not in s.send(b'a')
        assert b'completion' in s.send(b'l')
        s.send(b'\r'); s.send(b'\x1b')
        s.send(b':'); s.send(b'w'); s.send(b'\r', .7)
        assert s.path.read_text() == 'calculate\ncalculate\n'
        assert s.toml.read_text() == override
        # Startup and interactive saves must not bake in TOML overrides.
        s.toml.unlink()
        assert 'Completion minimum: 4' in s.report()


def commands(mode):
    with Sandbox() as s:
        s.native.write_text(f'input_mode "{mode}"\n')
        s.start()
        menu, out = s.palette('health', mode)
        assert b'Editorandoptionaltools' in rendered_text(menu), (mode, menu[-300:])
        assert b'Completionminimum' in rendered_text(out), (mode, out[-1000:])
        assert b'health' in out
        assert b'Language:text' in rendered_text(out)
        assert s.path.read_text() == 'calculate\n\n'
    with Sandbox() as s:
        s.native.write_text(f'input_mode "{mode}"\n')
        s.start()
        menu, out = s.palette('config', mode)
        assert b'EditTOMLuserconfiguration' in rendered_text(menu), (mode, menu[-300:])
        assert s.toml.exists(), (mode, out[-1000:])
        original = s.toml.read_bytes()
        assert b'Flow Science user overrides' in original
        assert b'config.toml' in out
        assert b'executablenotfound' not in rendered_text(out)
        assert s.path.read_text() == 'calculate\n\n'


def python_palette_and_existing_config():
    with Sandbox() as s:
        s.native.write_text('input_mode "science"\n')
        override = '# preserve exactly\ncompletion_min_chars = 3\n'
        s.toml.write_text(override)
        s.start()
        _, out = s.palette('health python', 'science')
        assert b'Language:python' in rendered_text(out)
        assert b'Configuredlanguageserver:ty' in rendered_text(out)
        _, out = s.palette('config', 'science')
        assert b'config.toml' in out
        assert s.toml.read_text() == override
        assert b'executablenotfound' not in rendered_text(out)


def default_palette():
    with Sandbox() as s:
        s.native.write_text('input_mode "science"\n')
        s.start()
        menu,out = s.palette('default-config','science')
        assert b'Showbuilt-inconfiguration' in rendered_text(menu)
        assert b'FlowScience:built-indefaults' in rendered_text(out)
        assert not s.toml.exists()


def reload():
    with Sandbox() as s:
        s.native.write_text('input_mode "science"\n')
        s.toml.write_text('completion_min_chars = 4\n')
        s.start()
        s.toml.write_text('completion_min_chars = 2\n')
        menu,out = s.palette('config-reload','science')
        assert b'Reloaduserconfiguration' in rendered_text(menu), menu[-500:]
        s.send(b'j'); s.send(b'i')
        assert b'completion' not in s.send(b'c')
        assert b'completion' in s.send(b'a')
        s.send(b'\r'); s.send(b'\x1b')
        s.send(b':'); s.send(b'w'); s.send(b'\r',.7)
        assert s.path.read_text() == 'calculate\ncalculate\n'


if __name__ == '__main__':
    tests = [('CLI defaults and TOML round trip',cli_defaults),
             ('override precedence and invalid rollback',precedence_and_invalid),
             ('tool presence without execution',tool_presence),
             ('TOML completion and no persistence leak',editor_override),
             ('default-config palette',default_palette), ('config-reload palette',reload),
             ('Python health and existing config',python_palette_and_existing_config)]
    tests += [(f'{mode} health/config palette',lambda mode=mode: commands(mode))
              for mode in ('science','helix','vim','flow')]
    def run(test):
        name,func = test
        func()
        return name + ': PASS'
    with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
        for result in pool.map(run,tests): print(result,flush=True)
