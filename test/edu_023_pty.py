"""Flow Edu 0.0.23: modal help, split headers, explicit quit and Flow Tab."""
import pexpect
import time
from helix2_015_pty import Sandbox, Frame, screen, CONFIG, keys
from science_005_pty import BINARY
from science_004_pty import Editor

F6 = b'\x1b[17~'


def help_dialog():
    for profile in ('flow', 'helix2', 'helix', 'vim', 'emacs'):
        with Sandbox() as s:
            s.toml.write_text(f'input_mode = "{profile}"\nspellcheck_enable = false\n')
            f = Frame(); f.feed(s.start())
            before = screen(f).splitlines()
            for close in (b'\x1b', F6):
                f.feed(s.send(F6, .7))
                assert 'Quick help' in screen(f) and 'Close (Esc / F6)' in screen(f), screen(f)
                f.feed(s.send(close, .7))
                after = screen(f).splitlines()
                assert 'Quick help' not in screen(f), screen(f)
                assert 'calculate' in '\n'.join(after), (profile, after)
                assert 'sample.txt' in after[-1], after[-1]
                assert before[0] == after[0], (profile, before, after)
            assert s.path.read_text() == 'calculate\n\n'
    print('F6 modal, Escape and F6 dismissal across profiles: PASS', flush=True)


def split_headers():
    for flag in ('--vsplit', '--hsplit'):
        with Sandbox() as s:
            s.toml.write_text(CONFIG)
            paths = [s.root/'pane-one.txt', s.root/'pane-two.txt']
            for path in paths:
                path.write_text('Some text\n')
            s.proc = pexpect.spawn(BINARY, ['-X','--no-stdin','--dark','-N',flag,*map(str, paths)],
                                   cwd=s.tmp.name, env=s.env, dimensions=(40,140), encoding=None)
            f = Frame(); f.feed(s.drain(2.5))
            # Exclude bottom status (which legitimately includes the active filename).
            body = '\n'.join(screen(f).splitlines()[:-1])
            for path in paths:
                assert body.count(path.name) == 1, (flag, path.name, body)
    print('One filename per split in the tab bar: PASS', flush=True)


def enter_quit(s, command):
    # Do not drain the final Enter: the old helper could consume EOF before
    # expect() saw it. Keep the actual output for a useful failure report.
    f = Frame()
    keys(s, [b':', command], f)
    s.proc.send(b'\r')
    try:
        s.proc.expect(pexpect.EOF, timeout=12)
    except pexpect.TIMEOUT as error:
        f.feed(s.proc.before)
        raise AssertionError((command, screen(f), s.proc.before[-1000:])) from error
    deadline = time.monotonic() + 3
    while s.proc.isalive() and time.monotonic() < deadline:
        time.sleep(.05)
    assert not s.proc.isalive(), command
    assert s.proc.exitstatus == 0, (command, s.proc.exitstatus, s.proc.signalstatus)


def quit_commands():
    for command in (b'q', b'qa', b'wq', b'wqa', b'q!', b'qa!'):
        with Sandbox() as s:
            print(f'Testing explicit :{command.decode()}', flush=True)
            s.toml.write_text(CONFIG)
            s.start()
            if command.startswith(b'w') or command.endswith(b'!'):
                keys(s, [b'i', b'X', b'\x1b'])
            enter_quit(s, command)
            expected = 'Xcalculate\n\n' if command.startswith(b'w') else 'calculate\n\n'
            assert s.path.read_text() == expected, (command, s.path.read_text())
    with Sandbox() as s:
        s.toml.write_text(CONFIG)
        f = Frame(); f.feed(s.start())
        keys(s, [b'i', b'X', b'\x1b', b':', b'q', b'\r'], f)
        assert s.proc.isalive() and 'unsaved changes' in screen(f), screen(f)
        f.feed(s.send(b'\x1b', .5))
        enter_quit(s, b'q!')
        assert s.path.read_text() == 'calculate\n\n'
    print('Explicit quit, save, and unsaved-change protection: PASS', flush=True)


def split_quit():
    for flag in ('--vsplit', '--hsplit'):
        for command in (b'q', b'wq', b'q!'):
            with Sandbox() as s:
                s.toml.write_text(CONFIG)
                paths = [s.root/'pane-one.txt', s.root/'pane-two.txt']
                paths[0].write_text('LeftMarker\n')
                paths[1].write_text('RightMarker\n')
                s.proc = pexpect.spawn(BINARY, ['-X','--no-stdin','--dark','-N',flag,*map(str, paths)],
                                       cwd=s.tmp.name, env=s.env, dimensions=(40,140), encoding=None)
                f = Frame(); f.feed(s.drain(2.5))
                assert 'LeftMarker' in screen(f) and 'RightMarker' in screen(f), screen(f)
                if command == b'wq':
                    keys(s, [b'i', b'X', b'\x1b'], f)
                keys(s, [b':', command, b'\r'], f)
                f.feed(s.drain(1.2))
                assert s.proc.isalive(), (flag, command)
                body = screen(f)
                assert 'RightMarker' in body and 'LeftMarker' not in body, (flag, command, body)
                assert paths[0].read_text() == ('XLeftMarker\n' if command == b'wq' else 'LeftMarker\n')
                assert paths[1].read_text() == 'RightMarker\n'
                enter_quit(s, b'q')
        for command in (b'qa', b'wqa', b'qa!'):
            with Sandbox() as s:
                s.toml.write_text(CONFIG)
                paths = [s.root/'pane-one.txt', s.root/'pane-two.txt']
                for path in paths:
                    path.write_text('Some text\n')
                s.proc = pexpect.spawn(BINARY, ['-X','--no-stdin','--dark','-N',flag,*map(str, paths)],
                                       cwd=s.tmp.name, env=s.env, dimensions=(40,140), encoding=None)
                s.drain(2.5)
                if command == b'wqa':
                    keys(s, [b'i', b'X', b'\x1b', b'g', b'z', b'i', b'Y', b'\x1b'])
                enter_quit(s, command)
                if command == b'wqa':
                    assert paths[0].read_text() == 'XSome text\n'
                    assert paths[1].read_text() == 'YSome text\n'
    print('HX2 close current split vs quit all: PASS', flush=True)


def flow_tab():
    # No ty/ruff installed in the isolated PATH. Use a single character, below
    # the automatic completion threshold. The next character tests cursor advance.
    with Editor(b'abc_word\nprint("X")\n', mode='flow', suffix='.py') as e:
        for _ in range(7):
            e.send(b'\x1b[C')
        e.type('f')
        e.send(b'\t'); e.type('Z')
        actual = e.save()
        lines = actual.splitlines()
        assert lines[0] == b'abc_word', actual
        assert lines[1].startswith(b'print("f') and lines[1].endswith(b'ZX")'), actual
        assert lines[1][8:-4] in (b' ', b'  ', b'   ', b'    ', b'\t'), actual
    with Editor(b'calculate\n\n', mode='flow') as e:
        assert b'completion' in e.type('ca')
        e.send(b'\t')
        e.expect(b'calculate\ncalculate\n')
    # Explicit Tab invokes local completion even with auto trigger disabled.
    # The second Tab accepts the displayed candidate; no LSP is installed.
    for other, text in ((None, b'calculate\n\n'), (b'calculate\n', b'other\n\n')):
        with Editor(text, mode='flow', other=other, config='completion_trigger "manual"\n') as e:
            e.type('ca')
            output = e.send(b'\t', .7)
            assert b'completion' in output, output
            e.send(b'\t')
            e.expect(text.splitlines()[0] + b'\ncalculate\n')
    print('Flow Tab inside text, explicit word lookup and completion acceptance: PASS', flush=True)


if __name__ == '__main__':
    for test in (help_dialog, split_headers, quit_commands, split_quit, flow_tab):
        test()
